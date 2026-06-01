//
//  CharacterDetailView.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import MapKit
import SwiftUI

/// Vista detallada de un personaje de Rick and Morty.
/// Despliega metadatos, ubicación geográfica en mapa y lista de episodios interactiva.
public struct VistaDetallePersonaje: View {
    
    // MARK: - Estados de SwiftUI
    
    /// Instancia del ViewModel observada para manejar la lógica del personaje.
    @StateObject private var viewModel: DetallePersonajeViewModel
    
    /// Controla si se despliega el mapa en pantalla completa en una hoja modal (sheet).
    @State private var mostrarMapaPantallaCompleta: Bool = false
    
    /// Región de mapa interactiva embebida.
    @State private var regionMapaMini: MKCoordinateRegion
    
    /// Constructor que recibe el personaje inicial e inicializa el ViewModel.
    ///
    /// - Parameter personaje: El modelo de personaje a detallar.
    public init(personaje: PersonajeModel) {
        let vm = DetallePersonajeViewModel(personaje: personaje)
        _viewModel = StateObject(wrappedValue: vm)
        
        // Inicializamos la región del mapa embebido apuntando a la coordenada simulada del personaje
        let coord = personaje.coordenadaMapa
        _regionMapaMini = State(initialValue: MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: coord.latitud, longitude: coord.longitud),
            span: MKCoordinateSpan(latitudeDelta: 10.0, longitudeDelta: 10.0)
        ))
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // 1. Imagen del Personaje en Alta Calidad y Detalle
                headerImagenAvatar
                
                VStack(alignment: .leading, spacing: 20) {
                    // 2. Título y botón de favoritos
                    seccionTituloYFavorito
                    
                    // 3. Ficha Técnica (Detalle de características)
                    seccionFichaTecnica
                    
                    // 4. Sección de Ubicación y Mapa Interactivo
                    seccionUbicacionYMapa
                    
                    // 5. Listado de Episodios con opción de marcarlos como vistos
                    seccionEpisodiosVistos
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            Task {
                await viewModel.recargarEstadoFavorito()
                await viewModel.descargarDetallesDeEpisodios()
            }
        }
        // Despliegue del mapa en pantalla completa
        .sheet(isPresented: $mostrarMapaPantallaCompleta) {
            VistaMapaCompletoModal(personaje: viewModel.personaje)
        }
    }
    
    // MARK: - Subvistas y Componentes
    
    /// Cabecera con la imagen completa del personaje.
    private var headerImagenAvatar: some View {
        VistaImagenCacheada(url: viewModel.personaje.urlImagen)
            .frame(maxWidth: .infinity, maxHeight: 320)
            .clipped()
            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
    }
    
    /// Nombre y botón interactivo para agregar/quitar de favoritos.
    private var seccionTituloYFavorito: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.personaje.nombre)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                HStack(spacing: 8) {
                    Circle()
                        .fill(colorDeEstado(viewModel.personaje.estado))
                        .frame(width: 10, height: 10)
                    Text("\(traducirEstado(viewModel.personaje.estado)) - \(viewModel.personaje.especie)")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Botón de Favorito
            Button(action: {
                Task {
                    await viewModel.alternarFavorito()
                }
            }) {
                Image(systemName: viewModel.personaje.esFavorito ? "heart.fill" : "heart")
                    .font(.system(size: 28))
                    .foregroundColor(viewModel.personaje.esFavorito ? .red : .gray)
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            }
            .accessibilityLabel("Marcar como favorito")
        }
    }
    
    /// Tarjeta que detalla el género, origen y última ubicación textual.
    private var seccionFichaTecnica: some View {
        VStack(spacing: 12) {
            CeldaInformacionView(titulo: "Género", valor: traducirGenero(viewModel.personaje.genero), icono: "person.circle.fill")
            Divider()
            CeldaInformacionView(titulo: "Origen", valor: viewModel.personaje.origen.nombre, icono: "globe")
            Divider()
            CeldaInformacionView(titulo: "Última Ubicación", valor: viewModel.personaje.ultimaUbicacion.nombre, icono: "map")
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
    }
    
    /// Muestra un mapa MapKit embebido con la ubicación falsa del personaje.
    private var seccionUbicacionYMapa: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Última Ubicación (Mapa)")
                .font(.headline)
                .foregroundColor(.primary)
            
            ZStack(alignment: .bottomTrailing) {
                // Mini Mapa interactivo
                Map(coordinateRegion: $regionMapaMini, annotationItems: [PinMapaPersonaje(
                    coordenada: CLLocationCoordinate2D(
                        latitude: viewModel.personaje.coordenadaMapa.latitud,
                        longitude: viewModel.personaje.coordenadaMapa.longitud
                    ),
                    personaje: viewModel.personaje
                )]) { pin in
                    MapMarker(coordinate: pin.coordenada, tint: .accentColor)
                }
                .frame(height: 160)
                .cornerRadius(14)
                .disabled(true) // Deshabilitamos interacciones en la miniatura para evitar conflictos al scrollear
                
                // Botón de pantalla completa
                Button(action: { mostrarMapaPantallaCompleta = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "map.fill")
                        Text("Ver en Mapa")
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .padding(8)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                    .padding(8)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(.systemGray4), lineWidth: 1)
            )
        }
    }
    
    /// Lista de episodios en los que participa el personaje con checklist para marcarlos como vistos.
    private var seccionEpisodiosVistos: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Episodios en los que aparece (\(viewModel.personaje.urlsEpisodios.count))")
                .font(.headline)
                .foregroundColor(.primary)
                .padding(.top, 8)
            
            if viewModel.cargandoEpisodios {
                HStack {
                    Spacer()
                    ProgressView("Cargando capítulos...")
                        .padding()
                    Spacer()
                }
            } else if viewModel.episodios.isEmpty {
                Text("No se pudieron cargar los detalles de los episodios.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
            } else {
                VStack(spacing: 8) {
                    ForEach(viewModel.episodios) { episodio in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(episodio.codigoEpisodio)
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.accentColor)
                                
                                Text(episodio.nombre)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            }
                            
                            Spacer()
                            
                            // Checkbox para marcar episodio como Visto
                            Button(action: {
                                Task {
                                    await viewModel.alternarEpisodioVisto(paraElEpisodio: episodio)
                                }
                            }) {
                                Image(systemName: episodio.fueVisto ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundColor(episodio.fueVisto ? .green : .gray)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.02), radius: 4, x: 0, y: 2)
                    }
                }
            }
        }
    }
    
    // MARK: - Métodos y Traductores Auxiliares
    
    private func colorDeEstado(_ estado: String) -> Color {
        switch estado.lowercased() {
        case "alive": return .green
        case "dead": return .red
        default: return .gray
        }
    }
    
    private func traducirEstado(_ estado: String) -> String {
        switch estado.lowercased() {
        case "alive": return "Vivo"
        case "dead": return "Muerto"
        case "unknown": return "Desconocido"
        default: return estado
        }
    }
    
    private func traducirGenero(_ genero: String) -> String {
        switch genero.lowercased() {
        case "male": return "Masculino"
        case "female": return "Femenino"
        case "genderless": return "Sin género"
        case "unknown": return "Desconocido"
        default: return genero
        }
    }
}

// MARK: - Celda de Ficha Técnica Auxiliar

/// Componente de fila estilizada para la ficha técnica del personaje.
struct CeldaInformacionView: View {
    let titulo: String
    let valor: String
    let icono: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icono)
                .foregroundColor(.accentColor)
                .frame(width: 24, height: 24)
                .background(Color.accentColor.opacity(0.1))
                .cornerRadius(6)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(valor)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            Spacer()
        }
    }
}

// MARK: - Modal de Mapa de Pantalla Completa

/// Modal interactivo para ver el mapa de ubicación del personaje en pantalla completa.
struct VistaMapaCompletoModal: View {
    let personaje: PersonajeModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var region: MKCoordinateRegion
    
    init(personaje: PersonajeModel) {
        self.personaje = personaje
        let coord = personaje.coordenadaMapa
        _region = State(initialValue: MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: coord.latitud, longitude: coord.longitud),
            span: MKCoordinateSpan(latitudeDelta: 2.0, longitudeDelta: 2.0)
        ))
    }
    
    var body: some View {
        NavigationStack {
            Map(coordinateRegion: $region, annotationItems: [PinMapaPersonaje(
                coordenada: CLLocationCoordinate2D(
                    latitude: personaje.coordenadaMapa.latitud,
                    longitude: personaje.coordenadaMapa.longitud
                ),
                personaje: personaje
            )]) { pin in
                MapAnnotation(coordinate: pin.coordenada) {
                    VStack(spacing: 4) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title)
                            .foregroundColor(.red)
                            .shadow(color: .black.opacity(0.2), radius: 3)
                        
                        Text(personaje.nombre)
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(.systemBackground).opacity(0.9))
                            .cornerRadius(4)
                            .shadow(radius: 2)
                    }
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("Última Ubicación")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cerrar") {
                        dismiss()
                    }
                }
            }
        }
    }
}
