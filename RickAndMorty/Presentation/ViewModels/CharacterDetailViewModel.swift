//
//  CharacterDetailViewModel.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel encargado de gestionar la lógica de negocio y presentación para la pantalla de detalle de un personaje.
@MainActor
public final class DetallePersonajeViewModel: ObservableObject {
    
    // MARK: - Propiedades Publicadas (State UI)
    
    /// El personaje actual que se está detallando.
    @Published public var personaje: PersonajeModel
    
    /// Listado de episodios detallados asociados al personaje.
    @Published public private(set) var episodios = [EpisodioModel]()
    
    /// Bandera que indica si se están cargando los detalles de los episodios en paralelo.
    @Published public private(set) var cargandoEpisodios: Bool = false
    
    // MARK: - Dependencias Inyectadas
    
    /// Repositorio de personajes inyectado.
    @Inyectado private var repositorioPersonajes: RepositorioPersonajesProtocol
    /// Repositorio de episodios inyectado.
    @Inyectado private var repositorioEpisodios: RepositorioEpisodiosProtocol
    
    /// Inicializador del ViewModel. Recibe el personaje inicial del cual se mostrará el detalle.
    ///
    /// - Parameter personaje: Modelo de personaje inicial.
    public init(personaje: PersonajeModel) {
        self.personaje = personaje
        RegistradorEstructurado.registrar(
            mensaje: "DetallePersonajeViewModel inicializado para: \(personaje.nombre) (ID: \(personaje.id)).",
            nivel: .depuracion
        )
    }
    
    /// Alterna el estado favorito del personaje localmente y actualiza la UI.
    public func alternarFavorito() async {
        do {
            let nuevoEstadoFav = try await repositorioPersonajes.alternarEstadoFavorito(delPersonaje: personaje)
            self.personaje.esFavorito = nuevoEstadoFav
            
            // Notificamos un cambio general en los favoritos
            NotificationCenter.default.post(name: NSNotification.Name("FavoritosActualizados"), object: nil)
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error al alternar favorito para \(personaje.nombre): \(error.localizedDescription)",
                nivel: .error
            )
        }
    }
    
    /// Alterna el estado de "visto" de un episodio específico.
    ///
    /// - Parameter episodio: El modelo de episodio a alternar.
    public func alternarEpisodioVisto(paraElEpisodio episodio: EpisodioModel) async {
        do {
            let nuevoEstadoVisto = try await repositorioEpisodios.alternarEstadoEpisodioVisto(urlEpisodio: episodio.url)
            
            // Buscamos el índice y actualizamos en memoria para refrescar la UI
            if let indice = episodios.firstIndex(where: { $0.url == episodio.url }) {
                episodios[indice].fueVisto = nuevoEstadoVisto
            }
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error al cambiar estado visto del episodio \(episodio.codigoEpisodio): \(error.localizedDescription)",
                nivel: .error
            )
        }
    }
    
    /// Descarga en paralelo todos los detalles de los episodios en los que participa el personaje.
    /// Utiliza un Task Group para realizar consultas concurrentes asíncronas optimizadas y aprovecha la caché local de episodios.
    public func descargarDetallesDeEpisodios() async {
        let urls = personaje.urlsEpisodios
        guard !urls.isEmpty else {
            self.episodios = []
            return
        }
        
        self.cargandoEpisodios = true
        RegistradorEstructurado.registrar(
            mensaje: "Iniciando descarga concurrente estructurada para \(urls.count) episodios de \(personaje.nombre).",
            nivel: .info
        )
        
        do {
            // Ejecutamos descargas concurrentes en un TaskGroup que soporta errores
            let episodiosDescargados = try await withThrowingTaskGroup(of: EpisodioModel.self) { grupo -> [EpisodioModel] in
                for url in urls {
                    grupo.addTask {
                        // El repositorio internamente consulta la caché antes de realizar peticiones de red
                        let episodioDetalle = try await self.repositorioEpisodios.obtenerDetallesEpisodio(desdeUrl: url)
                        // Consultamos si ya fue visto
                        let fueVisto = try await self.repositorioEpisodios.esEpisodioVisto(urlEpisodio: url)
                        
                        var episodioFinal = episodioDetalle
                        episodioFinal.fueVisto = fueVisto
                        return episodioFinal
                    }
                }
                
                var listaEpisodios = [EpisodioModel]()
                for try await episodio in grupo {
                    listaEpisodios.append(episodio)
                }
                
                // Ordenamos numéricamente por ID para mostrarlos en orden cronológico correcto
                return listaEpisodios.sorted { $0.id < $1.id }
            }
            
            self.episodios = episodiosDescargados
            RegistradorEstructurado.registrar(
                mensaje: "Se cargaron y ordenaron los \(episodiosDescargados.count) episodios correctamente.",
                nivel: .info
            )
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error concurrente descargando episodios de \(personaje.nombre): \(error.localizedDescription)",
                nivel: .error
            )
        }
        
        self.cargandoEpisodios = false
    }
    
    /// Recarga el estado favorito del personaje desde la base de datos local (por ejemplo, si cambió en otra pantalla).
    public func recargarEstadoFavorito() async {
        do {
            let esFav = try await repositorioPersonajes.esPersonajeFavorito(idPersonaje: personaje.id)
            if personaje.esFavorito != esFav {
                personaje.esFavorito = esFav
            }
        } catch {
            // Error silencioso de recarga de estado de favoritos
        }
    }
}
