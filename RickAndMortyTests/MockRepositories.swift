//
//  MockRepositories.swift
//  RickAndMortyTests
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import LocalAuthentication
@testable import RickAndMorty

/// Mock del repositorio de personajes para pruebas unitarias.
final class MockRepositorioPersonajes: RepositorioPersonajesProtocol {
    
    var personajesSimulados: [PersonajeModel] = []
    var totalPaginasSimuladas: Int = 1
    var debeLanzarError: Bool = false
    var errorALanzar: Error = NSError(domain: "MockError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Error simulado en personajes"])
    
    var llamadasObtenerPersonajesCount = 0
    var ultimosFiltros: (nombre: String?, estado: String?, especie: String?)?
    
    func obtenerPersonajesPaginados(
        numeroPagina: Int,
        nombreFiltro: String?,
        estadoFiltro: String?,
        especieFiltro: String?
    ) async throws -> (personajes: [PersonajeModel], totalPaginas: Int) {
        llamadasObtenerPersonajesCount += 1
        ultimosFiltros = (nombreFiltro, estadoFiltro, especieFiltro)
        
        if debeLanzarError {
            throw errorALanzar
        }
        return (personajesSimulados, totalPaginasSimuladas)
    }
    
    var favoritosSimulados: [PersonajeModel] = []
    
    func obtenerPersonajesFavoritos() async throws -> [PersonajeModel] {
        if debeLanzarError {
            throw errorALanzar
        }
        return favoritosSimulados
    }
    
    var registroFavoritoLlamadas = 0
    
    func alternarEstadoFavorito(delPersonaje personaje: PersonajeModel) async throws -> Bool {
        registroFavoritoLlamadas += 1
        if debeLanzarError {
            throw errorALanzar
        }
        
        // Si ya está en favoritos lo removemos, si no lo agregamos
        if let indice = favoritosSimulados.firstIndex(where: { $0.id == personaje.id }) {
            favoritosSimulados.remove(at: indice)
            return false
        } else {
            var personajeMod = personaje
            personajeMod.esFavorito = true
            favoritosSimulados.append(personajeMod)
            return true
        }
    }
    
    func esPersonajeFavorito(idPersonaje: Int) async throws -> Bool {
        return favoritosSimulados.contains(where: { $0.id == idPersonaje })
    }
    
    func obtenerPersonajePorId(idPersonaje: Int) async throws -> PersonajeModel? {
        return personajesSimulados.first(where: { $0.id == idPersonaje })
    }
}

/// Mock del repositorio de episodios para pruebas unitarias.
final class MockRepositorioEpisodios: RepositorioEpisodiosProtocol {
    
    var episodiosSimulados: [String: EpisodioModel] = [:]
    var debeLanzarError: Bool = false
    
    var episodiosVistos = Set<String>()
    
    func obtenerDetallesEpisodio(desdeUrl urlEpisodio: String) async throws -> EpisodioModel {
        if debeLanzarError {
            throw NSError(domain: "MockError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Error simulado en episodios"])
        }
        
        if let simulado = episodiosSimulados[urlEpisodio] {
            return simulado
        }
        
        // Devolvemos uno genérico por defecto
        return EpisodioModel(id: urlEpisodio.hashValue, nombre: "Episodio Genérico Mock", codigoEpisodio: "S01E01", url: urlEpisodio)
    }
    
    func alternarEstadoEpisodioVisto(urlEpisodio: String) async throws -> Bool {
        if debeLanzarError {
            throw NSError(domain: "MockError", code: 400, userInfo: [NSLocalizedDescriptionKey: "Error simulado en episodios"])
        }
        
        if episodiosVistos.contains(urlEpisodio) {
            episodiosVistos.remove(urlEpisodio)
            return false
        } else {
            episodiosVistos.insert(urlEpisodio)
            return true
        }
    }
    
    func esEpisodioVisto(urlEpisodio: String) async throws -> Bool {
        return episodiosVistos.contains(urlEpisodio)
    }
}

/// Mock del servicio de autenticación biométrica para pruebas unitarias.
final class MockServicioAutenticacionBiometrica: ServicioAutenticacionBiometricaProtocol {
    
    var esAutenticacionBiometricaDisponible: Bool = true
    var tipoBiometriaDisponible: LABiometryType = .faceID
    
    var debeSerAutenticacionExitosa: Bool = true
    var debeLanzarError: Bool = false
    
    func autenticarUsuario(conMotivo motivo: String) async throws -> Bool {
        if debeLanzarError {
            throw NSError(domain: "LAErrorDomain", code: LAError.biometryNotAvailable.rawValue, userInfo: [NSLocalizedDescriptionKey: "Autenticación biométrica fallida"])
        }
        return debeSerAutenticacionExitosa
    }
}
