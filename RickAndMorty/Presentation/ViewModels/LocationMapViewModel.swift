//
//  LocationMapViewModel.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import CoreLocation
import Foundation
import MapKit
import SwiftUI
import Combine

/// Representación de un pin o marcador interactivo en el mapa para un personaje.
public struct PinMapaPersonaje: Identifiable, Hashable {
    /// Identificador único del pin (mismo ID del personaje).
    public var id: Int { personaje.id }
    /// Coordenadas de latitud y longitud.
    public let coordenada: CLLocationCoordinate2D
    /// Modelo de personaje asociado.
    public let personaje: PersonajeModel
    
    /// Conformidad al protocolo Hashable para manipulación eficiente en colecciones.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    /// Comparación de igualdad entre pines.
    public static func == (lhs: PinMapaPersonaje, rhs: PinMapaPersonaje) -> Bool {
        return lhs.id == rhs.id
    }
}

/// ViewModel encargado de controlar la lógica de la pantalla del mapa global interactivo.
@MainActor
public final class MapaUbicacionesViewModel: ObservableObject {
    
    // MARK: - Propiedades Publicadas (State UI)
    
    /// Arreglo de pines de personajes a dibujar en el mapa.
    @Published public private(set) var pinesMapa = [PinMapaPersonaje]()
    
    /// Región visible actual del mapa (Cámara del MapKit).
    @Published public var regionMapa = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 35.0, longitude: -55.0),
        span: MKCoordinateSpan(latitudeDelta: 40.0, longitudeDelta: 40.0)
    )
    
    /// Personaje seleccionado actualmente al tocar un pin (para mostrar la tarjeta de previsualización).
    @Published public var personajeSeleccionado: PersonajeModel? = nil
    
    // MARK: - Dependencias Inyectadas
    
    /// Repositorio de personajes inyectado.
    @Inyectado private var repositorioPersonajes: RepositorioPersonajesProtocol
    
    /// Inicializador básico.
    public init() {
        RegistradorEstructurado.registrar(mensaje: "MapaUbicacionesViewModel inicializado.", nivel: .depuracion)
    }
    
    /// Carga todos los personajes cacheados en la base de datos local para poblar el mapa de pines.
    /// Esto permite ver dónde se encuentran físicamente en un mapa terrestre simulado.
    public func cargarUbicacionesDePersonajes() async {
        do {
            // Para poblar el mapa de manera robusta, leemos personajes de la caché local
            let favoritos = try await repositorioPersonajes.obtenerPersonajesFavoritos()
            
            // También cargamos la primera página de la caché offline para tener más pines iniciales
            let (personajesCache, _) = try await repositorioPersonajes.obtenerPersonajesPaginados(
                numeroPagina: 1,
                nombreFiltro: nil,
                estadoFiltro: nil,
                especieFiltro: nil
            )
            
            // Combinamos sin duplicados utilizando un Set
            var todosLosPersonajes = Array(Set(favoritos + personajesCache))
            
            // Si la base está totalmente vacía porque es la primera ejecución, intentamos descargar de la red
            if todosLosPersonajes.isEmpty {
                let (personajesRed, _) = try await repositorioPersonajes.obtenerPersonajesPaginados(
                    numeroPagina: 1,
                    nombreFiltro: nil,
                    estadoFiltro: nil,
                    especieFiltro: nil
                )
                todosLosPersonajes = personajesRed
            }
            
            // Convertimos los personajes cargados en pines
            self.pinesMapa = todosLosPersonajes.map { personaje in
                PinMapaPersonaje(
                    coordenada: CLLocationCoordinate2D(
                        latitude: personaje.coordenadaMapa.latitud,
                        longitude: personaje.coordenadaMapa.longitud
                    ),
                    personaje: personaje
                )
            }
            
            RegistradorEstructurado.registrar(
                mensaje: "Pines del mapa generados exitosamente. Total pines: \(pinesMapa.count)",
                nivel: .info
            )
            
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error cargando personajes para el mapa: \(error.localizedDescription)",
                nivel: .error
            )
        }
    }
    
    /// Mueve el centro del mapa a la ubicación de un personaje en particular (por ejemplo, al redirigir desde la pantalla de detalle).
    ///
    /// - Parameter personaje: El personaje al cual hacer foco.
    public func enfocarPersonajeEnMapa(dePersonaje personaje: PersonajeModel) {
        let coord = personaje.coordenadaMapa
        
        withAnimation(.easeInOut) {
            self.regionMapa = MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: coord.latitud, longitude: coord.longitud),
                span: MKCoordinateSpan(latitudeDelta: 8.0, longitudeDelta: 8.0)
            )
            self.personajeSeleccionado = personaje
        }
        
        RegistradorEstructurado.registrar(
            mensaje: "Enfocando mapa en ubicación simulada de \(personaje.nombre) en (\(coord.latitud), \(coord.longitud)).",
            nivel: .info
        )
    }
}
