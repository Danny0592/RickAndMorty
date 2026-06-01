//
//  FavoritesView.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import SwiftUI

/// Vista que muestra los personajes favoritos del usuario.
/// Requiere autenticación biométrica (Face ID o Touch ID) para acceder a los datos.
public struct VistaFavoritos: View {
    
    // MARK: - Estados de SwiftUI
    
    /// Instancia del ViewModel observada para coordinar favoritos y biometría.
    @StateObject private var viewModel = FavoritosViewModel()
    
    /// Estilo de grilla de dos columnas.
    private let columnasGrid = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    /// Inicializador por defecto.
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.estaAutenticado {
                    // Vista protegida desbloqueada
                    vistaContenidoFavoritos
                } else {
                    // Pantalla de bloqueo de seguridad biométrica
                    pantallaBloqueoBiometrico
                }
            }
            .navigationTitle("Favoritos")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                // Botón de bloqueo comentado: permitía cerrar sesión manualmente
                // if viewModel.estaAutenticado {
                //     ToolbarItem(placement: .navigationBarTrailing) {
                //         Button(action: { viewModel.cerrarSesionSegura() }) {
                //             Image(systemName: "lock.fill")
                //                 .foregroundColor(.red)
                //         }
                //         .accessibilityLabel("Cerrar sesión segura")
                //     }
                // }
            }
            .task {
                await viewModel.solicitarAutenticacionBiometrica()
            }
            .onAppear {
                viewModel.estaAutenticado = false
            }
        }
    }
    
    // MARK: - Subvistas y Componentes
    
    /// Pantalla de bloqueo que solicita biometría al usuario.
    private var pantallaBloqueoBiometrico: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Icono de candado con animación estilizada
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.1))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "faceid")
                    .font(.system(size: 64))
                    .foregroundColor(.accentColor)
            }
            .padding(.bottom, 8)
            
            Text("Sección Protegida")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text("Para ver tus personajes favoritos, es necesario verificar tu identidad mediante Face ID o Touch ID.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            // Mensaje de error si la biometría falló
            if let errorMsg = viewModel.mensajeErrorBiometrico {
                Text(errorMsg)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            
            // Botón de autenticación
            Button(action: {
                Task {
                    await viewModel.solicitarAutenticacionBiometrica()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "lock.open.fill")
                    Text("Autenticar Dispositivo")
                }
                .fontWeight(.bold)
                .padding()
                .frame(maxWidth: 240)
                .background(Color.accentColor)
                .foregroundColor(.white)
                .cornerRadius(12)
                .shadow(color: .accentColor.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            
            Spacer()
        }
    }
    
    /// Grilla que muestra los favoritos de Core Data.
    private var vistaContenidoFavoritos: some View {
        Group {
            if viewModel.cargandoFavoritos {
                ProgressView("Cargando favoritos...")
            } else if viewModel.favoritos.isEmpty {
                // Estado vacío de favoritos
                VStack(spacing: 16) {
                    Image(systemName: "heart.slash")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)
                    Text("No tienes favoritos")
                        .font(.title3)
                        .fontWeight(.bold)
                    Text("Explora el catálogo de personajes en la pestaña principal y marca tus favoritos presionando el corazón ❤️ en los detalles.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .padding()
            } else {
                ScrollView {
                    LazyVGrid(columns: columnasGrid, spacing: 16) {
                        ForEach(viewModel.favoritos) { personaje in
                            NavigationLink(destination: VistaDetallePersonaje(personaje: personaje)) {
                                TarjeaPersonajeView(personaje: personaje)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding()
                }
            }
        }
    }
}
