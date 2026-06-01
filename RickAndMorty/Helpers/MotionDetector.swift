//
//  MotionDetector.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import SwiftUI
import UIKit

extension NSNotification.Name {
    /// Nombre de la notificación personalizada para indicar que el dispositivo fue agitado.
    public static let dispositivoAgitado = NSNotification.Name("DispositivoAgitadoNotificacion")
}

// MARK: - Extensión UIWindow para interceptar eventos de movimiento de agitación.
extension UIWindow {
    /// Intercepta la finalización de un evento de movimiento físico en la ventana principal.
    ///
    /// - Parameters:
    ///   - movimiento: Subtipo del evento de movimiento (por ejemplo, agitación).
    ///   - evento: El evento completo entregado por el sistema operativo.
    open override func motionEnded(_ movimiento: UIEvent.EventSubtype, with evento: UIEvent?) {
        if movimiento == .motionShake {
            RegistradorEstructurado.registrar(
                mensaje: "Se detectó movimiento de agitación físico (Sensor Acelerómetro). Enviando notificación.",
                nivel: .info
            )
            // Emitimos la notificación globalmente
            NotificationCenter.default.post(name: .dispositivoAgitado, object: nil)
        }
        super.motionEnded(movimiento, with: evento)
    }
}

/// Modificador de vista SwiftUI para responder al gesto físico de agitación del dispositivo.
public struct ModificadorGestoAgitacion: ViewModifier {
    /// Acción de retorno (closure) a ejecutar cuando ocurre la agitación.
    let accionAlAgitar: () -> Void
    
    /// Aplica el modificador a la jerarquía de vistas de SwiftUI.
    public func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: .dispositivoAgitado)) { _ in
                // Ejecutamos la acción en el hilo principal
                DispatchQueue.main.async {
                    self.accionAlAgitar()
                }
            }
    }
}

extension View {
    /// Permite asociar una acción de callback cuando el usuario agita físicamente el dispositivo.
    ///
    /// - Parameter accion: Closure a ejecutar cuando se detecta la agitación.
    /// - Returns: Una vista modificada capaz de escuchar el evento.
    public func alAgitarDispositivo(ejecutar accion: @escaping () -> Void) -> some View {
        self.modifier(ModificadorGestoAgitacion(accionAlAgitar: accion))
    }
}
