//
//  Models.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation

/// Representación de una coordenada geográfica para pintar en los mapas.
public struct CoordenadaGeografica: Codable, Hashable {
    /// Latitud geográfica.
    public let latitud: Double
    /// Longitud geográfica.
    public let longitud: Double
    
    /// Inicializador completo de la coordenada.
    public init(latitud: Double, longitud: Double) {
        self.latitud = latitud
        self.longitud = longitud
    }
}

/// Modelo de dominio que representa a una ubicación de la API de Rick and Morty.
public struct UbicacionPersonaje: Codable, Hashable {
    /// Nombre descriptivo del lugar (ej. "Earth (C-137)", "Citadel of Ricks").
    public let nombre: String
    /// URL para consultar los detalles de la ubicación en la API externa.
    public let url: String
    
    /// Inicializador completo de la ubicación del personaje.
    public init(nombre: String, url: String) {
        self.nombre = nombre
        self.url = url
    }
}

/// Modelo de dominio principal que representa a un Personaje de Rick and Morty.
public struct PersonajeModel: Identifiable, Codable, Hashable {
    /// Identificador único del personaje.
    public let id: Int
    /// Nombre completo del personaje.
    public let nombre: String
    /// Estado vital (ej. "Alive", "Dead", "unknown").
    public let estado: String
    /// Especie biológica del personaje (ej. "Human", "Alien").
    public let especie: String
    /// Género del personaje (ej. "Male", "Female", "Genderless", "unknown").
    public let genero: String
    /// Subespecie o tipo detallado (opcional).
    public let tipo: String
    /// URL de la imagen del avatar del personaje.
    public let urlImagen: String
    /// Lugar de origen del personaje.
    public let origen: UbicacionPersonaje
    /// Último lugar registrado del personaje.
    public let ultimaUbicacion: UbicacionPersonaje
    /// Lista de URLs de los episodios en los que aparece.
    public let urlsEpisodios: [String]
    /// Bandera que indica si el personaje fue marcado como favorito por el usuario de forma local.
    public var esFavorito: Bool
    
    /// Coordenadas de mapa simuladas de forma determinista basándose en la última ubicación conocida y el ID.
    public var coordenadaMapa: CoordenadaGeografica {
        let nombreUbi = ultimaUbicacion.nombre
        if nombreUbi.isEmpty || nombreUbi.lowercased() == "unknown" {
            // Ubicación por defecto en las oficinas de Apple en Infinite Loop, Cupertino.
            return CoordenadaGeografica(latitud: 37.33182, longitud: -122.03118)
        }
        
        // Generamos un hash numérico determinista a partir de los bytes del nombre de la ubicación
        let hashNombre = nombreUbi.utf8.reduce(0) { $0 + Int($1) }
        
        // Calculamos latitud y longitud usando funciones trigonométricas basadas en el hash y el ID del personaje
        // para dar una dispersión natural pero consistente.
        let semillaLat = sin(Double(hashNombre) + Double(id))
        let semillaLon = cos(Double(hashNombre) * Double(id))
        
        // Latitudes distribuidas entre 15.0 y 55.0 (América del Norte y Europa en promedio)
        let latitudSimulada = 35.0 + (semillaLat * 20.0)
        // Longitudes distribuidas entre -120.0 y 10.0
        let longitudSimulada = -55.0 + (semillaLon * 65.0)
        
        return CoordenadaGeografica(latitud: latitudSimulada, longitud: longitudSimulada)
    }
    
    /// Inicializador completo del personaje de Rick and Morty.
    public init(
        id: Int,
        nombre: String,
        estado: String,
        especie: String,
        genero: String,
        tipo: String,
        urlImagen: String,
        origen: UbicacionPersonaje,
        ultimaUbicacion: UbicacionPersonaje,
        urlsEpisodios: [String],
        esFavorito: Bool = false
    ) {
        self.id = id
        self.nombre = nombre
        self.estado = estado
        self.especie = especie
        self.genero = genero
        self.tipo = tipo
        self.urlImagen = urlImagen
        self.origen = origen
        self.ultimaUbicacion = ultimaUbicacion
        self.urlsEpisodios = urlsEpisodios
        self.esFavorito = esFavorito
    }
}

/// Modelo de dominio que representa a un Episodio de la serie.
public struct EpisodioModel: Identifiable, Codable, Hashable {
    /// Identificador único del episodio obtenido de la API o URL.
    public let id: Int
    /// Nombre o título del episodio (ej. "Pilot").
    public let nombre: String
    /// Código del episodio (ej. "S01E01").
    public let codigoEpisodio: String
    /// URL completa para consultar los detalles del episodio.
    public let url: String
    /// Bandera local que indica si el episodio fue marcado como visto por el usuario.
    public var fueVisto: Bool
    
    /// Inicializador completo de un episodio.
    public init(id: Int, nombre: String, codigoEpisodio: String, url: String, fueVisto: Bool = false) {
        self.id = id
        self.nombre = nombre
        self.codigoEpisodio = codigoEpisodio
        self.url = url
        self.fueVisto = fueVisto
    }
    
    /// Devuelve el código del episodio y nombre combinados de forma estética (ej. "S01E01 - Pilot").
    public var presentacionFormateada: String {
        return "\(codigoEpisodio) - \(nombre)"
    }
}
