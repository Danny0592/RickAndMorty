//
//  CharacterListViewModel.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import SwiftUI
import Combine

/// Estado de la interfaz de usuario para el listado de personajes.
public enum EstadoVistaListado {
    /// Carga inicial del listado.
    case cargandoInicial
    /// Cargando más personajes en la parte inferior (paginación activa).
    case cargandoMas
    /// Datos cargados correctamente y listos para mostrar.
    case cargado
    /// No se encontraron personajes para los criterios de filtro indicados.
    case vacio
    /// Ocurrió un error al intentar obtener la información.
    case error(mensaje: String)
}

/// ViewModel encargado de controlar el flujo de datos y la lógica de la pantalla del listado principal de personajes.
@MainActor
public final class ListadoPersonajesViewModel: ObservableObject {
    
    // MARK: - Propiedades Publicadas (State UI)
    
    /// Listado de personajes cargados actualmente.
    @Published public private(set) var personajes = [PersonajeModel]()
    
    /// Estado general actual de la vista.
    @Published public var estadoVista: EstadoVistaListado = .cargandoInicial
    
    /// Texto ingresado en la barra de búsqueda para filtrar personajes por nombre.
    @Published public var textoBusqueda: String = "" {
        didSet {
            if textoBusqueda != oldValue {
                solicitarBusquedaConDebounce()
            }
        }
    }
    
    /// Estado de vida del personaje para filtrar ("Todos", "Alive", "Dead", "unknown").
    @Published public var filtroEstado: String = "Todos" {
        didSet {
            if filtroEstado != oldValue {
                Task { await obtenerPersonajes(reiniciarListado: true) }
            }
        }
    }
    
    /// Especie de personaje para filtrar. Valor vacío significa "Todas las especies".
    @Published public var filtroEspecie: String = "" {
        didSet {
            if filtroEspecie != oldValue {
                // Al ser una selección de opción fija (no texto libre), disparamos inmediatamente
                Task { await obtenerPersonajes(reiniciarListado: true) }
            }
        }
    }
    
    // MARK: - Propiedades de Control de Paginación e Inyección
    
    /// Repositorio de personajes inyectado.
    @Inyectado private var repositorio: RepositorioPersonajesProtocol
    
    /// Página actual en la consulta al servidor.
    private var paginaActual: Int = 1
    /// Total de páginas disponibles en el servidor para los filtros actuales.
    private var totalPaginasDisponibles: Int = 1
    /// Tarea asíncrona de búsqueda activa para poder cancelarla si el usuario sigue escribiendo (Debounce).
    private var tareaBusquedaActiva: Task<Void, Never>?
    
    /// Inicializador del ViewModel. Registra el inicio.
    public init() {
        RegistradorEstructurado.registrar(mensaje: "ListadoPersonajesViewModel inicializado.", nivel: .depuracion)
    }
    
    /// Carga los personajes desde el repositorio.
    ///
    /// - Parameter reiniciarListado: Indica si se debe limpiar la lista actual y empezar desde la página 1.
    public func obtenerPersonajes(reiniciarListado: Bool = false) async {
        if reiniciarListado {
            paginaActual = 1
            estadoVista = .cargandoInicial
        } else {
            // Si ya estamos cargando o no hay más páginas por cargar, cancelamos la llamada.
            guard case .cargado = estadoVista, paginaActual < totalPaginasDisponibles else { return }
            paginaActual += 1
            estadoVista = .cargandoMas
        }
        
        RegistradorEstructurado.registrar(
            mensaje: "Cargando personajes. Página: \(paginaActual). Filtros -> Nombre: '\(textoBusqueda)', Estado: '\(filtroEstado)', Especie: '\(filtroEspecie)'.",
            nivel: .info
        )
        
        do {
            let resultado = try await repositorio.obtenerPersonajesPaginados(
                numeroPagina: paginaActual,
                nombreFiltro: textoBusqueda,
                estadoFiltro: filtroEstado,
                especieFiltro: filtroEspecie
            )
            
            totalPaginasDisponibles = resultado.totalPaginas
            
            if reiniciarListado {
                personajes = resultado.personajes
            } else {
                personajes.append(contentsOf: resultado.personajes)
                var idsUnicos = Set<Int>()
                personajes = personajes.filter { idsUnicos.insert($0.id).inserted }
            }
            
            if personajes.isEmpty {
                estadoVista = .vacio
            } else {
                estadoVista = .cargado
            }
            
            RegistradorEstructurado.registrar(
                mensaje: "Personajes cargados con éxito. Conteo total actual: \(personajes.count)",
                nivel: .info
            )
            
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error al cargar personajes: \(error.localizedDescription)",
                nivel: .error
            )
            estadoVista = .error(mensaje: error.localizedDescription)
        }
    }
    
    /// Carga la siguiente página de personajes cuando el usuario llega al final del scroll de la lista.
    ///
    /// - Parameter personajeActual: El personaje que está a punto de renderizarse.
    public func cargarSiguientePaginaSiEsNecesario(alMostrarPersonaje personajeActual: PersonajeModel) {
        // Ejecutamos la carga si el personaje actual que se renderiza es uno de los últimos 3 de la lista.
        guard let index = personajes.firstIndex(where: { $0.id == personajeActual.id }),
              index >= personajes.count - 3 else {
            return
        }
        
        Task {
            await obtenerPersonajes(reiniciarListado: false)
        }
    }
    
    /// Ejecuta el refresco de pantalla mediante pull-to-refresh.
    public func refrescarListado() async {
        RegistradorEstructurado.registrar(mensaje: "Solicitud de refresco mediante Pull to Refresh.", nivel: .info)
        await obtenerPersonajes(reiniciarListado: true)
    }
    
    /// Selecciona aleatoriamente un personaje del listado actual.
    ///
    /// - Returns: Un modelo de personaje, o nil si la lista está vacía.
    public func obtenerPersonajeAleatorio() -> PersonajeModel? {
        guard !personajes.isEmpty else {
            RegistradorEstructurado.registrar(
                mensaje: "Se intentó obtener personaje aleatorio pero la lista de personajes está vacía.",
                nivel: .advertencia
            )
            return nil
        }
        let indiceAleatorio = Int.random(in: 0..<personajes.count)
        let personaje = personajes[indiceAleatorio]
        RegistradorEstructurado.registrar(
            mensaje: "Personaje aleatorio seleccionado por agitación física del dispositivo: \(personaje.nombre)",
            nivel: .info
        )
        return personaje
    }
    
    // MARK: - Métodos de Control Interno (Debounce)
    
    /// Cancela la tarea de búsqueda previa y programa una nueva en 400ms para evitar múltiples peticiones HTTP al escribir rápido.
    private func solicitarBusquedaConDebounce() {
        tareaBusquedaActiva?.cancel()
        
        tareaBusquedaActiva = Task {
            try? await Task.sleep(nanoseconds: 400_000_000) // Debounce de 400 milisegundos
            
            if Task.isCancelled { return }
            
            await obtenerPersonajes(reiniciarListado: true)
        }
    }
}
