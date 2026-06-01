//
//  MainTabView.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import SwiftUI

/// Vista principal contenedora que maneja las pestañas de navegación (TabBar).
public struct VistaPrincipalTabs: View {
    
    /// Selección de la pestaña activa.
    @State private var pestanaSeleccionada: Int = 0
    
    /// Inicializador por defecto.
    public init() {}
    
    public var body: some View {
        TabView(selection: $pestanaSeleccionada) {
            
            // Pestaña 1: Directorio del Listado de Personajes
            VistaListadoPersonajes()
                .tabItem {
                    Label("Personajes", systemImage: "person.3.fill")
                }
                .tag(0)
            
            // Pestaña 2: Listado de Favoritos resguardado por Biometría
            VistaFavoritos()
                .tabItem {
                    Label("Favoritos", systemImage: "heart.fill")
                }
                .tag(1)
            
            // Pestaña 3: Mapa interactivo con ubicaciones simuladas
            VistaMapaUbicaciones()
                .tabItem {
                    Label("Mapa", systemImage: "map.fill")
                }
                .tag(2)
        }
        .tint(.accentColor) // Color uniforme de énfasis de la aplicación
        .onChange(of: pestanaSeleccionada) { nuevaPestana in
            RegistradorEstructurado.registrar(
                mensaje: "El usuario cambió a la pestaña de navegación: \(nombreDePestana(nuevaPestana)) (Tag: \(nuevaPestana))",
                nivel: .info
            )
        }
    }
    
    // MARK: - Auxiliar de Logging
    
    /// Devuelve el nombre descriptivo de la pestaña activa basándose en el tag.
    private func nombreDePestana(_ tag: Int) -> String {
        switch tag {
        case 0: return "Catálogo de Personajes"
        case 1: return "Favoritos"
        case 2: return "Mapa de Ubicaciones"
        default: return "Desconocido"
        }
    }
}
