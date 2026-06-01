//
//  Resolver.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import Foundation

/// Contenedor de Inyección de Dependencias (Service Locator) personalizado.
/// Permite registrar y resolver dependencias de forma centralizada y desacoplada.
public final class ContenedorDependencias {
    
    /// Instancia única y global del contenedor (patrón Singleton).
    public static let compartido = ContenedorDependencias()
    
    /// Diccionario en memoria para almacenar los closures de creación (factories) indexados por una clave única de tipo.
    private var fabricas = [String: () -> Any]()
    
    /// Cola de despacho sincronizada para garantizar que el registro y resolución de dependencias sea seguro para subprocesos (thread-safe).
    private let colaSincronizacion = DispatchQueue(label: "com.pruebatecnica.ContenedorDependencias.cola", attributes: .concurrent)
    
    /// Constructor privado para evitar instanciación externa.
    private init() {}
    
    /// Registra un tipo de dependencia con su fábrica correspondiente.
    ///
    /// - Parameters:
    ///   - tipo: El protocolo o clase base que se registrará.
    ///   - fabrica: Closure que devuelve una instancia concreta que conforma al tipo.
    public func registrar<T>(_ tipo: T.Type, fabrica: @escaping () -> T) {
        colaSincronizacion.sync(flags: .barrier) {
            let clave = String(describing: tipo)
            self.fabricas[clave] = fabrica
            RegistradorEstructurado.registrar(
                mensaje: "Dependencia registrada exitosamente para el tipo: [\(clave)]",
                nivel: .depuracion
            )
        }
    }
    
    /// Resuelve y devuelve una instancia registrada para el tipo solicitado.
    ///
    /// - Parameter tipo: El protocolo o clase a resolver.
    /// - Returns: Una instancia concreta que conforma al tipo.
    public func resolver<T>(_ tipo: T.Type) -> T {
        var fabrica: (() -> Any)?
        
        colaSincronizacion.sync {
            let clave = String(describing: tipo)
            fabrica = fabricas[clave]
        }
        
        guard let fabricaExistente = fabrica else {
            RegistradorEstructurado.registrar(
                mensaje: "Falla crítica: Se intentó resolver un tipo no registrado: [\(String(describing: tipo))]",
                nivel: .error
            )
            fatalError("No se encontró ninguna fábrica registrada para el tipo: \(String(describing: tipo)). Asegúrese de registrar todas las dependencias antes del inicio de la aplicación.")
        }
        
        guard let instanciaResuelta = fabricaExistente() as? T else {
            RegistradorEstructurado.registrar(
                mensaje: "Falla crítica: La instancia fabricada para [\(String(describing: tipo))] no pudo convertirse al tipo solicitado.",
                nivel: .error
            )
            fatalError("Error de casteo al intentar resolver la dependencia para: \(String(describing: tipo))")
        }
        
        return instanciaResuelta
    }
}

/// Envoltura de propiedad (Property Wrapper) que permite inyectar dependencias de manera limpia e imperativa.
///
/// Uso:
/// ```swift
/// @Inyectado var characterRepository: CharacterRepositoryProtocol
/// ```
@propertyWrapper
public struct Inyectado<T> {
    
    /// Devuelve la instancia resuelta de la dependencia desde el contenedor compartido.
    public var wrappedValue: T {
        get {
            return ContenedorDependencias.compartido.resolver(T.self)
        }
    }
    
    /// Constructor por defecto para el inyector.
    public init() {}
}
