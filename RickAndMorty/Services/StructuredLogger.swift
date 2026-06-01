//
//  StructuredLogger.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation
import OSLog

/// Enum que define los diferentes niveles de severidad para el logging estructurado.
public enum NivelRegistro: String {
    /// Información para depuración detallada en desarrollo.
    case depuracion = "🔍 DEPURACIÓN"
    /// Información general del flujo de la aplicación.
    case info = "ℹ️ INFO"
    /// Advertencia sobre posibles problemas no críticos.
    case advertencia = "⚠️ ADVERTENCIA"
    /// Errores críticos que afectan la funcionalidad.
    case error = "🚨 ERROR"
}

/// Servicio encargado del registro de logs estructurados en la aplicación.
/// Permite un rastreo claro de eventos, llamadas a red, base de datos y errores.
public final class RegistradorEstructurado {
    
    /// Identificador único del subsistema de logs para filtrar en la consola de Xcode.
    private static let identificadorSubsistema = "com.pruebatecnica.RickAndMorty"
    
    /// Instancia de logger de OSLog para el registro nativo y eficiente en iOS.
    private static let loggerNativo = Logger(subsystem: identificadorSubsistema, category: "AppGeneral")
    
    /// Registra un mensaje estructurado con un nivel de severidad específico, incluyendo información del archivo y línea de ejecución.
    ///
    /// - Parameters:
    ///   - mensaje: El contenido o descripción del log.
    ///   - nivel: Nivel de severidad del registro (depuracion, info, advertencia, error).
    ///   - archivo: Nombre del archivo de código fuente donde se invoca el log (se autocompleta).
    ///   - funcion: Nombre de la función donde se invoca el log (se autocompleta).
    ///   - linea: Número de línea donde se invoca el log (se autocompleta).
    public static func registrar(
        mensaje: String,
        nivel: NivelRegistro,
        archivo: String = #file,
        funcion: String = #function,
        linea: Int = #line
    ) {
        // Extraemos solo el nombre del archivo de la ruta absoluta para mantener la salida limpia.
        let nombreArchivo = (archivo as NSString).lastPathComponent
        
        // Estructura uniforme del mensaje de log
        let mensajeFormateado = "[\(nivel.rawValue)] [\(nombreArchivo):\(linea)] en \(funcion) -> \(mensaje)"
        
        // Envía el mensaje estructurado a la consola y el sistema de logging de Apple
        switch nivel {
        case .depuracion:
            loggerNativo.debug("\(mensajeFormateado, privacy: .public)")
        case .info:
            loggerNativo.info("\(mensajeFormateado, privacy: .public)")
        case .advertencia:
            loggerNativo.warning("\(mensajeFormateado, privacy: .public)")
        case .error:
            loggerNativo.error("\(mensajeFormateado, privacy: .public)")
        }
    }
}
