//
//  FavoritesViewModel.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import LocalAuthentication
import SwiftUI
import Combine

/// ViewModel encargado de controlar la lógica de la pantalla de favoritos, garantizando acceso restringido por biometría.
@MainActor
public final class FavoritosViewModel: ObservableObject {
    
    // MARK: - Propiedades Publicadas (State UI)
    
    /// Lista de personajes favoritos cargados de la base de datos local.
    @Published public private(set) var favoritos = [PersonajeModel]()
    
    /// Indica si el usuario ha superado con éxito la prueba biométrica.
    @Published public var estaAutenticado: Bool = false
    
    /// Indica si se está realizando una tarea de carga en segundo plano.
    @Published public var cargandoFavoritos: Bool = false
    
    /// Mensaje de error a desplegar en caso de fallar la autenticación biométrica.
    @Published public var mensajeErrorBiometrico: String? = nil
    
    // MARK: - Dependencias Inyectadas
    
    /// Repositorio de personajes inyectado.
    @Inyectado private var repositorioPersonajes: RepositorioPersonajesProtocol
    /// Servicio de biometría inyectado.
    @Inyectado private var servicioBiometria: ServicioAutenticacionBiometricaProtocol
    
    /// Inicializador del ViewModel. Registra observadores para reaccionar a cambios en favoritos.
    public init() {
        RegistradorEstructurado.registrar(mensaje: "FavoritosViewModel inicializado.", nivel: .depuracion)
        
        // Escuchamos notificaciones globales de actualización para refrescar la lista reactivamente
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(manejarActualizacionFavoritos),
            name: NSNotification.Name("FavoritosActualizados"),
            object: nil
        )
    }
    
    /// Desasocia los observadores al destruirse el ViewModel.
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    /// Gatilla el proceso de autenticación biométrica (Face ID o Touch ID).
    /// Si es exitoso, procede a cargar la lista de personajes favoritos de la DB local.
    public func solicitarAutenticacionBiometrica() async {
        mensajeErrorBiometrico = nil
        
        // Si la biometría no está disponible, informamos directamente y permitimos omitir por accesibilidad.
        guard servicioBiometria.esAutenticacionBiometricaDisponible else {
            RegistradorEstructurado.registrar(
                mensaje: "Biometría no disponible en hardware. Saltando seguridad por fallback de simulador/desarrollo.",
                nivel: .advertencia
            )
            estaAutenticado = true
            await cargarPersonajesFavoritos()
            return
        }
        
        do {
            let resultado = try await servicioBiometria.autenticarUsuario(
                conMotivo: "Confirma tu identidad para acceder a la base de datos de personajes favoritos."
            )
            
            if resultado {
                estaAutenticado = true
                await cargarPersonajesFavoritos()
            } else {
                estaAutenticado = false
                mensajeErrorBiometrico = "Autenticación denegada. Intenta de nuevo."
            }
        } catch {
            estaAutenticado = false
            mensajeErrorBiometrico = error.localizedDescription
            RegistradorEstructurado.registrar(
                mensaje: "Error de autenticación biométrica: \(error.localizedDescription)",
                nivel: .error
            )
        }
    }
    
    /// Carga los personajes guardados como favoritos desde Core Data.
    public func cargarPersonajesFavoritos() async {
        guard estaAutenticado else { return }
        
        cargandoFavoritos = true
        do {
            favoritos = try await repositorioPersonajes.obtenerPersonajesFavoritos()
            RegistradorEstructurado.registrar(
                mensaje: "Favoritos cargados exitosamente de Core Data. Conteo: \(favoritos.count)",
                nivel: .info
            )
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Error consultando favoritos en base de datos: \(error.localizedDescription)",
                nivel: .error
            )
        }
        cargandoFavoritos = false
    }
    
    /// Quita la sesión de autenticación. Útil al salir de la pantalla de favoritos para obligar a autenticar la próxima vez.
    public func cerrarSesionSegura() {
        estaAutenticado = false
        favoritos = []
        mensajeErrorBiometrico = nil
        RegistradorEstructurado.registrar(
            mensaje: "Sesión segura cerrada. Los favoritos se ocultarán hasta la próxima autenticación.",
            nivel: .info
        )
    }
    
    /// Callback del observador de notificaciones para refrescar favoritos al instante.
    @objc private func manejarActualizacionFavoritos() {
        Task {
            await cargarPersonajesFavoritos()
        }
    }
}
