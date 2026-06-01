//
//  BiometricAuthService.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import LocalAuthentication

/// Protocolo que define los requerimientos para el servicio de autenticación biométrica.
public protocol ServicioAutenticacionBiometricaProtocol: AnyObject {
    /// Determina si el dispositivo actual soporta y tiene configurada la autenticación biométrica.
    var esAutenticacionBiometricaDisponible: Bool { get }
    
    /// Tipo de biometría soportado por el dispositivo (Face ID, Touch ID o ninguno).
    var tipoBiometriaDisponible: LABiometryType { get }
    
    /// Intenta autenticar al usuario utilizando biometría.
    /// - Parameter motivo: Explicación mostrada al usuario en el prompt (para Touch ID/código de respaldo).
    /// - Returns: Booleano que indica si la autenticación fue exitosa.
    /// - Throws: Un error de tipo `LAError` si la autenticación falla o no está disponible.
    func autenticarUsuario(conMotivo motivo: String) async throws -> Bool
}

/// Implementación del servicio de autenticación biométrica utilizando el framework LocalAuthentication de Apple.
public final class ServicioAutenticacionBiometrica: ServicioAutenticacionBiometricaProtocol {
    
    /// Constructor por defecto para el servicio de autenticación.
    public init() {}
    
    /// Determina si el dispositivo actual soporta y tiene configurada la autenticación biométrica.
    public var esAutenticacionBiometricaDisponible: Bool {
        let contexto = LAContext()
        var errorDeEvaluacion: NSError?
        let sePuedeEvaluar = contexto.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &errorDeEvaluacion)
        
        if let error = errorDeEvaluacion {
            RegistradorEstructurado.registrar(
                mensaje: "Disponibilidad biométrica no disponible. Código de error: \(error.code), Mensaje: \(error.localizedDescription)",
                nivel: .advertencia
            )
        }
        return sePuedeEvaluar
    }
    
    /// Tipo de biometría soportado por el dispositivo (Face ID, Touch ID o ninguno).
    public var tipoBiometriaDisponible: LABiometryType {
        let contexto = LAContext()
        var errorDeEvaluacion: NSError?
        _ = contexto.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &errorDeEvaluacion)
        return contexto.biometryType
    }
    
    /// Intenta autenticar al usuario utilizando Face ID o Touch ID de forma asíncrona.
    ///
    /// - Parameter motivo: El mensaje en español indicando el propósito de la solicitud de autenticación.
    /// - Returns: Un booleano que indica si la autenticación fue exitosa (`true`) o no (`false`).
    /// - Throws: Un error de tipo `Error` si ocurre una falla del sistema o cancelación.
    public func autenticarUsuario(conMotivo motivo: String) async throws -> Bool {
        let contexto = LAContext()
        
        // Permite la opción de cancelar o caer en el ingreso del código de desbloqueo del dispositivo
        contexto.localizedFallbackTitle = "Usar código del dispositivo"
        
        guard esAutenticacionBiometricaDisponible else {
            RegistradorEstructurado.registrar(
                mensaje: "Se intentó autenticar pero la biometría no está disponible en este dispositivo.",
                nivel: .advertencia
            )
            throw NSError(
                domain: "ServicioAutenticacionBiometrica",
                code: LAError.biometryNotAvailable.rawValue,
                userInfo: [NSLocalizedDescriptionKey: "Autenticación biométrica no configurada o no disponible en este dispositivo."]
            )
        }
        
        RegistradorEstructurado.registrar(
            mensaje: "Iniciando solicitud de autenticación biométrica del propietario con motivo: '\(motivo)'.",
            nivel: .info
        )
        
        do {
            // Evaluamos la política de autenticación mediante biometría de forma asíncrona
            let exito = try await contexto.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: motivo
            )
            
            RegistradorEstructurado.registrar(
                mensaje: "Resultado de autenticación biométrica: \(exito ? "ÉXITO" : "FALLO").",
                nivel: exito ? .info : .advertencia
            )
            return exito
        } catch let error as LAError {
            RegistradorEstructurado.registrar(
                mensaje: "Error de LocalAuthentication. Código: \(error.code.rawValue), Mensaje: \(error.localizedDescription)",
                nivel: .error
            )
            throw error
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Falla desconocida durante la autenticación biométrica: \(error.localizedDescription)",
                nivel: .error
            )
            throw error
        }
    }
}
