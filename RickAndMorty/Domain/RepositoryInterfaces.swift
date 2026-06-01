//
//  RepositoryInterfaces.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation

/// Interfaz del repositorio encargado de la gestión de personajes de Rick and Morty.
/// Conecta la fuente de datos externa (API) con el almacenamiento local (Core Data).
public protocol RepositorioPersonajesProtocol {
    
    /// Obtiene una lista paginada y opcionalmente filtrada de personajes de la API o base de datos.
    ///
    /// - Parameters:
    ///   - numeroPagina: El número de la página a cargar.
    ///   - nombreFiltro: Filtro opcional por el nombre del personaje.
    ///   - estadoFiltro: Filtro opcional por el estado vital (Alive, Dead, unknown).
    ///   - especieFiltro: Filtro opcional por la especie.
    /// - Returns: Una tupla con el listado de personajes y el total de páginas disponibles.
    func obtenerPersonajesPaginados(
        numeroPagina: Int,
        nombreFiltro: String?,
        estadoFiltro: String?,
        especieFiltro: String?
    ) async throws -> (personajes: [PersonajeModel], totalPaginas: Int)
    
    /// Obtiene todos los personajes guardados localmente como favoritos por el usuario.
    ///
    /// - Returns: Un arreglo de personajes marcados como favoritos.
    func obtenerPersonajesFavoritos() async throws -> [PersonajeModel]
    
    /// Marca o desmarca un personaje como favorito localmente en la base de datos.
    ///
    /// - Parameter personaje: El modelo de personaje a guardar o actualizar.
    /// - Returns: El nuevo estado de favorito del personaje (true si quedó guardado, false si se removió).
    func alternarEstadoFavorito(delPersonaje personaje: PersonajeModel) async throws -> Bool
    
    /// Consulta si un personaje con ID específico está guardado como favorito.
    ///
    /// - Parameter idPersonaje: Identificador único del personaje.
    /// - Returns: Booleano indicando el estado de favorito.
    func esPersonajeFavorito(idPersonaje: Int) async throws -> Bool
    
    /// Obtiene un personaje individual por su identificador.
    ///
    /// - Parameter idPersonaje: El identificador único a buscar.
    /// - Returns: El personaje encontrado, o nil si no existe.
    func obtenerPersonajePorId(idPersonaje: Int) async throws -> PersonajeModel?
}

/// Interfaz del repositorio encargado de la gestión de episodios de la serie.
/// Administra el detalle de cada episodio y la persistencia de su estado de "visto".
public protocol RepositorioEpisodiosProtocol {
    
    /// Obtiene la información detallada de un episodio a partir de su URL de API.
    /// Si el episodio ya fue descargado previamente, se devuelve la versión en caché local.
    ///
    /// - Parameter urlEpisodio: URL de la API del episodio a consultar.
    /// - Returns: El modelo detallado del episodio.
    func obtenerDetallesEpisodio(desdeUrl urlEpisodio: String) async throws -> EpisodioModel
    
    /// Marca o desmarca un episodio específico como "visto" por el usuario de forma local.
    ///
    /// - Parameter urlEpisodio: URL de la API del episodio.
    /// - Returns: El nuevo estado de visualización (true si fue visto, false en caso contrario).
    func alternarEstadoEpisodioVisto(urlEpisodio: String) async throws -> Bool
    
    /// Consulta localmente si un episodio ha sido marcado como visto.
    ///
    /// - Parameter urlEpisodio: URL de la API del episodio.
    /// - Returns: Booleano indicando si el episodio fue visto.
    func esEpisodioVisto(urlEpisodio: String) async throws -> Bool
}
