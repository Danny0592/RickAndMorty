//
//  CharacterListView.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import SwiftUI

/// Vista principal de la aplicación que muestra el catálogo de personajes de Rick and Morty.
public struct VistaListadoPersonajes: View {
    
    // MARK: - Estados de SwiftUI
    
    /// Instancia del ViewModel observada para refrescar los datos.
    @StateObject private var viewModel = ListadoPersonajesViewModel()
    
    /// Controla la presentación de la hoja (sheet) de detalle al agitar para ver un personaje aleatorio.
    @State private var personajeAleatorioSeleccionado: PersonajeModel? = nil
    
    /// Lista de especies conocidas en el universo Rick & Morty para ofrecer filtros rápidos al usuario.
    private let especiesDisponibles: [String] = [
        "Human", "Alien", "Humanoid", "Poopybutthole",
        "Mythological Creature", "Animal", "Robot",
        "Cronenberg", "Disease", "Unknown"
    ]
    
    /// Define las columnas del Grid para lograr una grilla de dos columnas responsiva y moderna.
    private let columnasGrid = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    /// Inicializador por defecto.
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                // Fondo oscuro con degradado premium
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 1. Barra de Búsqueda y Filtros
                    seccionFiltrosYBusqueda
                    
                    // 2. Control de Estados de la Interfaz
                    switch viewModel.estadoVista {
                    case .cargandoInicial:
                        Spacer()
                        ProgressView("Cargando portafolio...")
                            .scaleEffect(1.2)
                            .tint(.accentColor)
                        Spacer()
                        
                    case .vacio:
                        vistaEstadoVacio
                        
                    case .error(let mensaje):
                        vistaEstadoError(mensaje: mensaje)
                        
                    case .cargado, .cargandoMas:
                        vistaGrillaPersonajes
                    }
                }
            }
            .navigationTitle("Personajes")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        if let personajeRandom = viewModel.obtenerPersonajeAleatorio() {
                            personajeAleatorioSeleccionado = personajeRandom
                        }
                    }) {
                        Image(systemName: "shuffle")
                            .imageScale(.large)
                            .accessibilityLabel("Personaje aleatorio")
                    }
                }
            }
            // Agregamos sensor físico: al agitar, se selecciona y muestra un personaje aleatorio
            .alAgitarDispositivo {
                if let personajeRandom = viewModel.obtenerPersonajeAleatorio() {
                    personajeAleatorioSeleccionado = personajeRandom
                }
            }
            // Muestra la hoja de detalle del personaje aleatorio seleccionado
            .sheet(item: $personajeAleatorioSeleccionado) { personaje in
                NavigationStack {
                    VistaDetallePersonaje(personaje: personaje)
                        .toolbar {
                            ToolbarItem(placement: .navigationBarLeading) {
                                Button("Cerrar") {
                                    personajeAleatorioSeleccionado = nil
                                }
                            }
                        }
                }
            }
            .task {
                // Carga inicial solo si la lista está vacía
                if viewModel.personajes.isEmpty {
                    await viewModel.obtenerPersonajes(reiniciarListado: true)
                }
            }
        }
    }
    
    // MARK: - Subvistas y Componentes
    
    /// Panel superior que contiene la barra de búsqueda de nombre, los chips de especie y los botones de filtro por estado.
    private var seccionFiltrosYBusqueda: some View {
        VStack(spacing: 12) {
            // Barra de búsqueda por Nombre
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Buscar por nombre...", text: $viewModel.textoBusqueda)
                    .autocorrectionDisabled()
                if !viewModel.textoBusqueda.isEmpty {
                    Button(action: { viewModel.textoBusqueda = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .padding(.horizontal)
            
            // Chips de selección de especie (reemplaza el campo de texto libre)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "pawprint")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Especie")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    Spacer()
                    // Botón para limpiar selección si hay una activa
                    if !viewModel.filtroEspecie.isEmpty {
                        Button(action: { viewModel.filtroEspecie = "" }) {
                            Text("Limpiar")
                                .font(.caption2)
                                .foregroundColor(.accentColor)
                        }
                    }
                }
                .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(especiesDisponibles, id: \.self) { especie in
                            let estaSeleccionada = viewModel.filtroEspecie == especie
                            Button(action: {
                                // Si ya está seleccionada, deseleccionamos (toggle)
                                viewModel.filtroEspecie = estaSeleccionada ? "" : especie
                            }) {
                                HStack(spacing: 4) {
                                    if estaSeleccionada {
                                        Image(systemName: "checkmark")
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                    }
                                    Text(especie)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(estaSeleccionada ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                                .foregroundColor(estaSeleccionada ? .white : .primary)
                                .cornerRadius(20)
                                .shadow(color: .black.opacity(estaSeleccionada ? 0.15 : 0.0), radius: 4, x: 0, y: 2)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            
            // Botones de filtro rápido de Estado vital
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["Todos", "Alive", "Dead", "unknown"], id: \.self) { estado in
                        let esSeleccionado = viewModel.filtroEstado == estado
                        Button(action: { viewModel.filtroEstado = estado }) {
                            Text(traducirEstado(estado))
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(esSeleccionado ? Color.accentColor : Color(.secondarySystemGroupedBackground))
                                .foregroundColor(esSeleccionado ? .white : .primary)
                                .cornerRadius(20)
                                .shadow(color: .black.opacity(esSeleccionado ? 0.15 : 0.0), radius: 4, x: 0, y: 2)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 2)
    }
    
    /// Grilla de tarjetas que representa el listado paginado.
    private var vistaGrillaPersonajes: some View {
        ScrollView {
            LazyVGrid(columns: columnasGrid, spacing: 16) {
                ForEach(viewModel.personajes) { personaje in
                    NavigationLink(destination: VistaDetallePersonaje(personaje: personaje)) {
                        TarjeaPersonajeView(personaje: personaje)
                    }
                    .buttonStyle(PlainButtonStyle())
                    // Verificamos si es necesario cargar la siguiente página
                    .onAppear {
                        viewModel.cargarSiguientePaginaSiEsNecesario(alMostrarPersonaje: personaje)
                    }
                }
            }
            .padding()
            
            // Indicador de carga inferior para scroll infinito (paginación)
            if case .cargandoMas = viewModel.estadoVista {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding(.vertical, 16)
                    Spacer()
                }
            }
        }
        .refreshable {
            await viewModel.refrescarListado()
        }
    }
    
    /// Pantalla de estado vacío cuando no se encuentran resultados.
    private var vistaEstadoVacio: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            Text("No hay coincidencias")
                .font(.title3)
                .fontWeight(.bold)
            Text("Intenta ajustando los filtros de búsqueda o cambiando el término de consulta.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Limpiar Filtros") {
                viewModel.textoBusqueda = ""
                viewModel.filtroEspecie = ""
                viewModel.filtroEstado = "Todos"
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
            Spacer()
        }
    }
    
    /// Pantalla que despliega el error y permite reintentar la descarga.
    private func vistaEstadoError(mensaje: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 64))
                .foregroundColor(.red)
            Text("Ocurrió un error")
                .font(.title3)
                .fontWeight(.bold)
            Text(mensaje)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Reintentar") {
                Task {
                    await viewModel.obtenerPersonajes(reiniciarListado: true)
                }
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
    }
    
    // MARK: - Traductores de Idioma
    
    /// Traduce los estados técnicos de la API a palabras estéticas en español.
    private func traducirEstado(_ estado: String) -> String {
        switch estado.lowercased() {
        case "alive": return "Vivo"
        case "dead": return "Fallecido"
        case "unknown": return "Desconocido"
        default: return "Todos"
        }
    }
}

// MARK: - Tarjeta de Personaje Individual (Celda del Grid)

/// Celda de personaje que se renderiza dentro del Grid.
struct TarjeaPersonajeView: View {
    /// Personaje a desplegar.
    let personaje: PersonajeModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VistaImagenCacheada(url: personaje.urlImagen)
                .frame(height: 140)
                .clipped()
            
            // Sección de Datos
            VStack(alignment: .leading, spacing: 6) {
                Text(personaje.nombre)
                    .font(.headline)
                    .lineLimit(1)
                    .foregroundColor(.primary)
                
                HStack(spacing: 6) {
                    // Círculo de color dinámico según estado vital
                    Circle()
                        .fill(colorDeEstado(personaje.estado))
                        .frame(width: 8, height: 8)
                    
                    Text("\(traducirEstado(personaje.estado)) - \(personaje.especie)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 3)
    }
    
    // MARK: - Traductores de UI Internos
    
    private func traducirEstado(_ estado: String) -> String {
        switch estado.lowercased() {
        case "alive": return "Vivo"
        case "dead": return "Muerto"
        case "unknown": return "Desconocido"
        default: return estado
        }
    }
    
    private func colorDeEstado(_ estado: String) -> Color {
        switch estado.lowercased() {
        case "alive": return .green
        case "dead": return .red
        default: return .gray
        }
    }
}
