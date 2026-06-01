//
//  LocationMapView.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import MapKit
import SwiftUI

/// Vista de mapa interactiva global.
/// Despliega las coordenadas simuladas de todos los personajes almacenados en caché.
public struct VistaMapaUbicaciones: View {
    
    // MARK: - Estados de SwiftUI
    
    /// Instancia del ViewModel observada.
    @StateObject private var viewModel = MapaUbicacionesViewModel()
    
    /// Inicializador por defecto.
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // 1. Render del mapa principal interactivo
                Map(
                    coordinateRegion: $viewModel.regionMapa,
                    annotationItems: viewModel.pinesMapa
                ) { pin in
                    // Marcador de mapa interactivo personalizado
                    MapAnnotation(coordinate: pin.coordenada) {
                        BotonMarcadorMapa(
                            personaje: pin.personaje,
                            estaSeleccionado: viewModel.personajeSeleccionado?.id == pin.personaje.id
                        ) {
                            withAnimation(.spring()) {
                                viewModel.personajeSeleccionado = pin.personaje
                            }
                        }
                    }
                }
                .ignoresSafeArea(edges: .bottom)
                
                // 2. Tarjeta emergente de previsualización (Pop-up)
                if let personaje = viewModel.personajeSeleccionado {
                    TarjetaPrevisualizacionMapa(personaje: personaje) {
                        viewModel.personajeSeleccionado = nil
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding()
                    .padding(.bottom, 8)
                }
            }
            .navigationTitle("Ubicaciones")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        Task {
                            await viewModel.cargarUbicacionesDePersonajes()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("Actualizar mapa")
                }
            }
            .task {
                await viewModel.cargarUbicacionesDePersonajes()
            }
        }
    }
}

// MARK: - Botón Marcador de Mapa Personalizado

/// Marcador visual para los pines del mapa.
struct BotonMarcadorMapa: View {
    let personaje: PersonajeModel
    let estaSeleccionado: Bool
    let accionAlTocar: () -> Void
    
    var body: some View {
        Button(action: accionAlTocar) {
            VStack(spacing: 2) {
                // Pin visual
                Image(systemName: "mappin.circle.fill")
                    .font(estaSeleccionado ? .title : .body)
                    .foregroundColor(estaSeleccionado ? .accentColor : .red)
                    .scaleEffect(estaSeleccionado ? 1.3 : 1.0)
                    .shadow(color: .black.opacity(0.2), radius: 3, x: 0, y: 2)
                
                // Etiqueta del nombre (se muestra más grande si se selecciona)
                Text(personaje.nombre)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.systemBackground).opacity(0.9))
                    .foregroundColor(.primary)
                    .cornerRadius(4)
                    .shadow(color: .black.opacity(0.1), radius: 2)
            }
        }
        .scaleEffect(estaSeleccionado ? 1.1 : 0.9)
    }
}

// MARK: - Tarjeta Pop-up de Detalle en el Mapa

/// Tarjeta de previsualización que se despliega al tocar un pin en el mapa.
struct TarjetaPrevisualizacionMapa: View {
    let personaje: PersonajeModel
    let accionAlCerrar: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            VistaImagenCacheada(url: personaje.urlImagen)
                .frame(width: 60, height: 60)
                .cornerRadius(10)
                .clipped()
            
            // Textos descriptivos
            VStack(alignment: .leading, spacing: 4) {
                Text(personaje.nombre)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(personaje.ultimaUbicacion.nombre)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            // Botón de navegación al detalle
            NavigationLink(destination: VistaDetallePersonaje(personaje: personaje)) {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .foregroundColor(.accentColor)
            }
            
            // Botón cerrar
            Button(action: accionAlCerrar) {
                Image(systemName: "xmark")
                    .foregroundColor(.secondary)
                    .padding(6)
                    .background(Color(.systemGray6))
                    .clipShape(Circle())
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)
    }
}
