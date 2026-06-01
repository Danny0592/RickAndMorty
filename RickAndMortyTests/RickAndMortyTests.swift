//
//  RickAndMortyTests.swift
//  RickAndMortyTests
//
//  Created by daniel ortiz millan on 29/05/26.
//

import Testing
import Foundation
@testable import RickAndMorty

/// Suite principal de pruebas unitarias para la lógica de presentación de la aplicación Rick & Morty.
@Suite(.serialized) struct PruebasRickAndMortySuite {
    
    // MARK: - Helper de Configuración de Mocks
    
    /// Configura y registra los mocks de repositorio y servicios en el contenedor de dependencias antes de cada prueba.
    ///
    /// - Returns: Tupla que contiene las referencias a los mocks creados.
    @MainActor
    private func configurarContenedorConMocks() -> (
        repositorioPersonajes: MockRepositorioPersonajes,
        repositorioEpisodios: MockRepositorioEpisodios,
        servicioBiometria: MockServicioAutenticacionBiometrica
    ) {
        let mockP = MockRepositorioPersonajes()
        let mockE = MockRepositorioEpisodios()
        let mockB = MockServicioAutenticacionBiometrica()
        
        // Registramos en el contenedor de dependencias del proyecto principal
        ContenedorDependencias.compartido.registrar(RepositorioPersonajesProtocol.self) { mockP }
        ContenedorDependencias.compartido.registrar(RepositorioEpisodiosProtocol.self) { mockE }
        ContenedorDependencias.compartido.registrar(ServicioAutenticacionBiometricaProtocol.self) { mockB }
        
        return (mockP, mockE, mockB)
    }
    
    // MARK: - Pruebas de ListadoPersonajesViewModel
    
    /// Prueba que al cargar los personajes exitosamente de la API, se actualice la lista en memoria y el estado de la vista sea cargado.
    @Test func probarCargaPersonajesExitosa() async throws {
        let (mockP, _, _) = await configurarContenedorConMocks()
        
        let personajeMock = PersonajeModel(
            id: 1,
            nombre: "Rick Sanchez",
            estado: "Alive",
            especie: "Human",
            genero: "Male",
            tipo: "",
            urlImagen: "",
            origen: UbicacionPersonaje(nombre: "Earth", url: ""),
            ultimaUbicacion: UbicacionPersonaje(nombre: "Earth", url: ""),
            urlsEpisodios: []
        )
        
        mockP.personajesSimulados = [personajeMock]
        mockP.totalPaginasSimuladas = 2
        
        let viewModel = await ListadoPersonajesViewModel()
        
        // Ejecutamos la llamada asíncrona
        await viewModel.obtenerPersonajes(reiniciarListado: true)
        
        let personajes = await viewModel.personajes
        let estado = await viewModel.estadoVista
        
        #expect(personajes.count == 1)
        #expect(personajes.first?.nombre == "Rick Sanchez")
        
        if case .cargado = estado {
            #expect(true)
        } else {
            Issue.record("El estado de la vista debería ser .cargado")
        }
    }
    
    /// Prueba que al fallar la carga de personajes, se capture el mensaje de error y el estado cambie a error.
    @Test func probarCargaPersonajesConError() async throws {
        let (mockP, _, _) = await configurarContenedorConMocks()
        mockP.debeLanzarError = true
        
        let viewModel = await ListadoPersonajesViewModel()
        await viewModel.obtenerPersonajes(reiniciarListado: true)
        
        let personajes = await viewModel.personajes
        let estado = await viewModel.estadoVista
        
        #expect(personajes.isEmpty)
        
        if case .error(let mensaje) = estado {
            #expect(mensaje.contains("Error simulado"))
        } else {
            Issue.record("El estado de la vista debería ser .error")
        }
    }
    
    /// Prueba el comportamiento de selección aleatoria por sensor (sacudida del dispositivo).
    @Test func probarSeleccionPersonajeAleatorio() async throws {
        let (mockP, _, _) = await configurarContenedorConMocks()
        
        let p1 = PersonajeModel(id: 1, nombre: "Morty Smith", estado: "Alive", especie: "Human", genero: "Male", tipo: "", urlImagen: "", origen: UbicacionPersonaje(nombre: "", url: ""), ultimaUbicacion: UbicacionPersonaje(nombre: "", url: ""), urlsEpisodios: [])
        let p2 = PersonajeModel(id: 2, nombre: "Summer Smith", estado: "Alive", especie: "Human", genero: "Female", tipo: "", urlImagen: "", origen: UbicacionPersonaje(nombre: "", url: ""), ultimaUbicacion: UbicacionPersonaje(nombre: "", url: ""), urlsEpisodios: [])
        
        mockP.personajesSimulados = [p1, p2]
        
        let viewModel = await ListadoPersonajesViewModel()
        await viewModel.obtenerPersonajes(reiniciarListado: true)
        
        let personajeRandom = await viewModel.obtenerPersonajeAleatorio()
        
        #expect(personajeRandom != nil)
        #expect(personajeRandom?.id == 1 || personajeRandom?.id == 2)
    }
    
    // MARK: - Pruebas de DetallePersonajeViewModel
    
    /// Prueba el alternar el estado de favorito de un personaje en la base de datos local.
    @Test func probarAlternarFavoritoEnDetalle() async throws {
        let (mockP, _, _) = await configurarContenedorConMocks()
        
        let personaje = PersonajeModel(
            id: 10,
            nombre: "Alan Rails",
            estado: "Dead",
            especie: "Human",
            genero: "Male",
            tipo: "",
            urlImagen: "",
            origen: UbicacionPersonaje(nombre: "", url: ""),
            ultimaUbicacion: UbicacionPersonaje(nombre: "", url: ""),
            urlsEpisodios: []
        )
        
        let viewModel = await DetallePersonajeViewModel(personaje: personaje)
        
        // Primera ejecución: Agregar a favoritos
        await viewModel.alternarFavorito()
        let personajeMod1 = await viewModel.personaje
        #expect(personajeMod1.esFavorito == true)
        #expect(mockP.registroFavoritoLlamadas == 1)
        
        // Segunda ejecución: Quitar de favoritos
        await viewModel.alternarFavorito()
        let personajeMod2 = await viewModel.personaje
        #expect(personajeMod2.esFavorito == false)
        #expect(mockP.registroFavoritoLlamadas == 2)
    }
    
    /// Prueba la descarga concurrente y paralela de detalles de episodios con el Task Group.
    @Test func probarDescargaParalelaDeEpisodios() async throws {
        let (_, mockE, _) = await configurarContenedorConMocks()
        
        let personaje = PersonajeModel(
            id: 1,
            nombre: "Jerry Smith",
            estado: "Alive",
            especie: "Human",
            genero: "Male",
            tipo: "",
            urlImagen: "",
            origen: UbicacionPersonaje(nombre: "", url: ""),
            ultimaUbicacion: UbicacionPersonaje(nombre: "", url: ""),
            urlsEpisodios: [
                "https://rickandmortyapi.com/api/episode/1",
                "https://rickandmortyapi.com/api/episode/2"
            ]
        )
        
        let ep1 = EpisodioModel(id: 1, nombre: "Pilot", codigoEpisodio: "S01E01", url: "https://rickandmortyapi.com/api/episode/1")
        let ep2 = EpisodioModel(id: 2, nombre: "Lawnmower Dog", codigoEpisodio: "S01E02", url: "https://rickandmortyapi.com/api/episode/2")
        
        mockE.episodiosSimulados = [
            "https://rickandmortyapi.com/api/episode/1": ep1,
            "https://rickandmortyapi.com/api/episode/2": ep2
        ]
        
        let viewModel = await DetallePersonajeViewModel(personaje: personaje)
        await viewModel.descargarDetallesDeEpisodios()
        
        let episodios = await viewModel.episodios
        let cargando = await viewModel.cargandoEpisodios
        
        #expect(cargando == false)
        #expect(episodios.count == 2)
        #expect(episodios[0].nombre == "Pilot")
        #expect(episodios[1].nombre == "Lawnmower Dog")
    }
    
    // MARK: - Pruebas de FavoritosViewModel
    
    /// Prueba el comportamiento de la autenticación biométrica exitosa.
    @Test func probarAutenticacionBiometricaExitosa() async throws {
        let (mockP, _, mockB) = await configurarContenedorConMocks()
        mockB.debeSerAutenticacionExitosa = true
        
        let personajeFavorito = PersonajeModel(
            id: 2,
            nombre: "Morty Smith",
            estado: "Alive",
            especie: "Human",
            genero: "Male",
            tipo: "",
            urlImagen: "",
            origen: UbicacionPersonaje(nombre: "", url: ""),
            ultimaUbicacion: UbicacionPersonaje(nombre: "", url: ""),
            urlsEpisodios: [],
            esFavorito: true
        )
        mockP.favoritosSimulados = [personajeFavorito]
        
        let viewModel = await FavoritosViewModel()
        await viewModel.solicitarAutenticacionBiometrica()
        
        let autenticado = await viewModel.estaAutenticado
        let favoritos = await viewModel.favoritos
        
        #expect(autenticado == true)
        #expect(favoritos.count == 1)
        #expect(favoritos.first?.nombre == "Morty Smith")
    }
    
    /// Prueba que al fallar la autenticación biométrica, los favoritos permanezcan bloqueados y vacíos.
    @Test func probarAutenticacionBiometricaFallida() async throws {
        let (_, _, mockB) = await configurarContenedorConMocks()
        mockB.debeSerAutenticacionExitosa = false
        
        let viewModel = await FavoritosViewModel()
        await viewModel.solicitarAutenticacionBiometrica()
        
        let autenticado = await viewModel.estaAutenticado
        let favoritos = await viewModel.favoritos
        let errorMsg = await viewModel.mensajeErrorBiometrico
        
        #expect(autenticado == false)
        #expect(favoritos.isEmpty)
        #expect(errorMsg != nil)
    }
}
