//
//  APIClient.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation

/// Enumeración de los posibles errores que pueden ocurrir en las operaciones de red.
public enum ErrorDeRed: Error, LocalizedError {
    /// Ocurrió una falla de conexión física o de DNS.
    case errorDeConexion(Error)
    /// La URL generada es inválida o tiene parámetros corruptos.
    case urlInvalida
    /// El servidor devolvió una respuesta HTTP que no fue exitosa (código fuera del rango 200-299).
    case respuestaInvalida(codigo: Int)
    /// No se encontraron datos válidos en el cuerpo de la respuesta.
    case datosVacios
    /// Falló el proceso de decodificación JSON.
    case errorDeDecodificacion(Error)
    
    /// Descripción legible del error en español para mostrar en la interfaz de usuario.
    public var errorDescription: String? {
        switch self {
        case .errorDeConexion(let error):
            return "Error de conexión: \(error.localizedDescription). Por favor, revisa tu conexión a internet."
        case .urlInvalida:
            return "La dirección de consulta al servidor es inválida."
        case .respuestaInvalida(let codigo):
            return "El servidor devolvió un estado incorrecto (Código: \(codigo))."
        case .datosVacios:
            return "No se recibieron datos del servidor."
        case .errorDeDecodificacion(let error):
            return "Error al procesar los datos de respuesta: \(error.localizedDescription)."
        }
    }
}

// MARK: - DTOs (Data Transfer Objects) para mapear las respuestas de la API.

/// Estructura de información de paginación devuelta por la API.
public struct InfoPaginacionAPI: Codable {
    public let count: Int
    public let pages: Int
    public let next: String?
    public let prev: String?
}

/// Contenedor genérico para respuestas paginadas de la API.
public struct RespuestaAPIContenedor<T: Codable>: Codable {
    public let info: InfoPaginacionAPI
    public let results: [T]
}

/// DTO para la ubicación o el origen de un personaje.
public struct UbicacionDTO: Codable {
    public let name: String
    public let url: String
}

/// DTO para deserializar el personaje tal como lo devuelve la API de Rick and Morty.
public struct PersonajeDTO: Codable {
    public let id: Int
    public let name: String
    public let status: String
    public let species: String
    public let type: String
    public let gender: String
    public let image: String
    public let origin: UbicacionDTO
    public let location: UbicacionDTO
    public let episode: [String]
}

/// DTO para deserializar la información detallada de un episodio.
public struct EpisodioDTO: Codable {
    public let id: Int
    public let name: String
    public let episode: String
    public let url: String
}

// MARK: - API Client Service

/// Protocolo que define las llamadas de red disponibles para la API de Rick and Morty.
public protocol ClienteAPIProtocol: AnyObject {
    /// Obtiene personajes paginados con filtros opcionales.
    func obtenerPersonajesDeAPI(
        pagina: Int,
        nombre: String?,
        estado: String?,
        especie: String?
    ) async throws -> (personajes: [PersonajeDTO], totalPaginas: Int)
    
    /// Obtiene la información de un episodio dada su URL completa.
    func obtenerEpisodioDeAPI(desdeUrl urlStr: String) async throws -> EpisodioDTO
}

/// Cliente de red encargado de realizar las peticiones HTTP al API de Rick and Morty.
public final class ClienteAPI: ClienteAPIProtocol {
    
    /// URL base de la API.
    private let urlBase = "https://rickandmortyapi.com/api"
    /// Sesión de URLSession utilizada para realizar las tareas de red.
    private let sesionURL: URLSession
    
    /// Inicializador que permite inyectar una configuración de red personalizada.
    /// Por defecto configura un timeout de 10 segundos para evitar pantallas congeladas sin conexión.
    public init(sesionURL: URLSession = {
        let configuracion = URLSessionConfiguration.default
        configuracion.timeoutIntervalForRequest = 10
        configuracion.timeoutIntervalForResource = 15
        return URLSession(configuration: configuracion)
    }()) {
        self.sesionURL = sesionURL
    }
    
    /// Obtiene personajes paginados con filtros opcionales.
    /// Si la API devuelve un código 404, se asume que no hay coincidencias y devuelve un resultado vacío en lugar de un error.
    public func obtenerPersonajesDeAPI(
        pagina: Int,
        nombre: String?,
        estado: String?,
        especie: String?
    ) async throws -> (personajes: [PersonajeDTO], totalPaginas: Int) {
        // Construimos los parámetros de consulta
        var componentesURL = URLComponents(string: "\(urlBase)/character")
        var parametros = [URLQueryItem(name: "page", value: String(pagina))]
        
        if let nombre = nombre, !nombre.trimmingCharacters(in: .whitespaces).isEmpty {
            parametros.append(URLQueryItem(name: "name", value: nombre))
        }
        if let estado = estado, !estado.isEmpty, estado.lowercased() != "todos" {
            parametros.append(URLQueryItem(name: "status", value: estado))
        }
        if let especie = especie, !especie.trimmingCharacters(in: .whitespaces).isEmpty {
            parametros.append(URLQueryItem(name: "species", value: especie))
        }
        
        componentesURL?.queryItems = parametros
        
        guard let url = componentesURL?.url else {
            RegistradorEstructurado.registrar(mensaje: "Fallo al generar URL con filtros", nivel: .error)
            throw ErrorDeRed.urlInvalida
        }
        
        RegistradorEstructurado.registrar(
            mensaje: "Realizando petición HTTP GET a: \(url.absoluteString)",
            nivel: .info
        )
        
        do {
            let (datos, respuesta) = try await sesionURL.data(for: URLRequest(url: url))
            
            guard let respuestaHTTP = respuesta as? HTTPURLResponse else {
                RegistradorEstructurado.registrar(mensaje: "La respuesta de red no es HTTPURLResponse", nivel: .error)
                throw ErrorDeRed.respuestaInvalida(codigo: -1)
            }
            
            // Si la API no encuentra personajes con los filtros dados, devuelve 404.
            // Para dar una mejor experiencia de usuario, devolvemos un arreglo vacío con 0 páginas.
            if respuestaHTTP.statusCode == 404 {
                RegistradorEstructurado.registrar(
                    mensaje: "La API devolvió código 404: Sin coincidencias para la búsqueda. Devolviendo lista vacía.",
                    nivel: .info
                )
                return ([], 0)
            }
            
            guard (200...299).contains(respuestaHTTP.statusCode) else {
                RegistradorEstructurado.registrar(
                    mensaje: "Respuesta HTTP fallida con código: \(respuestaHTTP.statusCode)",
                    nivel: .error
                )
                throw ErrorDeRed.respuestaInvalida(codigo: respuestaHTTP.statusCode)
            }
            
            let decodificador = JSONDecoder()
            let respuestaDecodificada = try decodificador.decode(RespuestaAPIContenedor<PersonajeDTO>.self, from: datos)
            
            RegistradorEstructurado.registrar(
                mensaje: "Petición exitosa. Se descargaron \(respuestaDecodificada.results.count) personajes. Total páginas: \(respuestaDecodificada.info.pages)",
                nivel: .info
            )
            return (respuestaDecodificada.results, respuestaDecodificada.info.pages)
            
        } catch let error as URLError {
            RegistradorEstructurado.registrar(
                mensaje: "Error físico de conexión: \(error.localizedDescription)",
                nivel: .error
            )
            throw ErrorDeRed.errorDeConexion(error)
        } catch let error as DecodingError {
            RegistradorEstructurado.registrar(
                mensaje: "Error al deserializar JSON de personajes: \(error.localizedDescription)",
                nivel: .error
            )
            throw ErrorDeRed.errorDeDecodificacion(error)
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Falla de red no identificada: \(error.localizedDescription)",
                nivel: .error
            )
            throw error
        }
    }
    
    /// Obtiene la información detallada de un episodio dada su URL de API completa.
    public func obtenerEpisodioDeAPI(desdeUrl urlStr: String) async throws -> EpisodioDTO {
        guard let url = URL(string: urlStr) else {
            RegistradorEstructurado.registrar(mensaje: "URL de episodio inválida: \(urlStr)", nivel: .error)
            throw ErrorDeRed.urlInvalida
        }
        
        RegistradorEstructurado.registrar(
            mensaje: "Realizando petición HTTP GET para episodio a: \(url.absoluteString)",
            nivel: .info
        )
        
        do {
            let (datos, respuesta) = try await sesionURL.data(for: URLRequest(url: url))
            
            guard let respuestaHTTP = respuesta as? HTTPURLResponse else {
                RegistradorEstructurado.registrar(mensaje: "La respuesta del episodio no es HTTPURLResponse", nivel: .error)
                throw ErrorDeRed.respuestaInvalida(codigo: -1)
            }
            
            guard (200...299).contains(respuestaHTTP.statusCode) else {
                RegistradorEstructurado.registrar(
                    mensaje: "Respuesta HTTP de episodio fallida con código: \(respuestaHTTP.statusCode)",
                    nivel: .error
                )
                throw ErrorDeRed.respuestaInvalida(codigo: respuestaHTTP.statusCode)
            }
            
            let decodificador = JSONDecoder()
            let episodioDTO = try decodificador.decode(EpisodioDTO.self, from: datos)
            
            RegistradorEstructurado.registrar(
                mensaje: "Episodio descargado con éxito: \(episodioDTO.episode) - \(episodioDTO.name)",
                nivel: .info
            )
            return episodioDTO
            
        } catch let error as URLError {
            RegistradorEstructurado.registrar(
                mensaje: "Error de conexión al descargar episodio: \(error.localizedDescription)",
                nivel: .error
            )
            throw ErrorDeRed.errorDeConexion(error)
        } catch let error as DecodingError {
            RegistradorEstructurado.registrar(
                mensaje: "Error al deserializar JSON de episodio: \(error.localizedDescription)",
                nivel: .error
            )
            throw ErrorDeRed.errorDeDecodificacion(error)
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Falla al descargar episodio: \(error.localizedDescription)",
                nivel: .error
            )
            throw error
        }
    }
}
