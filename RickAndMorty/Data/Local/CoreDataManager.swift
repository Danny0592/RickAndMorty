//
//  CoreDataManager.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import CoreData
import Foundation

/// Administrador central de la persistencia local de la aplicación utilizando Core Data.
/// Inicializa la base de datos de manera programática para evitar dependencias de archivos .xcdatamodeld.
public final class AdministradorCoreData {
    
    /// Instancia compartida para acceso global (patrón Singleton).
    public static let compartido = AdministradorCoreData()
    
    /// Contenedor persistente que encapsula el almacenamiento de Core Data.
    public let contenedorPersistente: NSPersistentContainer
    
    /// Inicializador privado que configura el modelo de datos dinámicamente y carga el almacén persistente.
    private init() {
        let modeloManagedObject = NSManagedObjectModel()
        
        // 1. Configuración de la entidad CharacterEntity
        let entidadPersonaje = NSEntityDescription()
        entidadPersonaje.name = "CharacterEntity"
        entidadPersonaje.managedObjectClassName = "NSManagedObject"
        
        // Atributo id (Clave primaria)
        let atrId = NSAttributeDescription()
        atrId.name = "id"
        atrId.attributeType = .integer64AttributeType
        atrId.isOptional = false
        
        // Atributo name
        let atrName = NSAttributeDescription()
        atrName.name = "name"
        atrName.attributeType = .stringAttributeType
        atrName.isOptional = true
        
        // Atributo status
        let atrStatus = NSAttributeDescription()
        atrStatus.name = "status"
        atrStatus.attributeType = .stringAttributeType
        atrStatus.isOptional = true
        
        // Atributo species
        let atrSpecies = NSAttributeDescription()
        atrSpecies.name = "species"
        atrSpecies.attributeType = .stringAttributeType
        atrSpecies.isOptional = true
        
        // Atributo gender
        let atrGender = NSAttributeDescription()
        atrGender.name = "gender"
        atrGender.attributeType = .stringAttributeType
        atrGender.isOptional = true
        
        // Atributo type
        let atrType = NSAttributeDescription()
        atrType.name = "type"
        atrType.attributeType = .stringAttributeType
        atrType.isOptional = true
        
        // Atributo image (URL)
        let atrImage = NSAttributeDescription()
        atrImage.name = "image"
        atrImage.attributeType = .stringAttributeType
        atrImage.isOptional = true
        
        // Atributos de Origen
        let atrOriginName = NSAttributeDescription()
        atrOriginName.name = "originName"
        atrOriginName.attributeType = .stringAttributeType
        atrOriginName.isOptional = true
        
        let atrOriginUrl = NSAttributeDescription()
        atrOriginUrl.name = "originUrl"
        atrOriginUrl.attributeType = .stringAttributeType
        atrOriginUrl.isOptional = true
        
        // Atributos de Última Ubicación
        let atrLocName = NSAttributeDescription()
        atrLocName.name = "locName"
        atrLocName.attributeType = .stringAttributeType
        atrLocName.isOptional = true
        
        let atrLocUrl = NSAttributeDescription()
        atrLocUrl.name = "locUrl"
        atrLocUrl.attributeType = .stringAttributeType
        atrLocUrl.isOptional = true
        
        // Lista de episodios concatenados por coma o formato JSON string
        let atrEpisodes = NSAttributeDescription()
        atrEpisodes.name = "episodes"
        atrEpisodes.attributeType = .stringAttributeType
        atrEpisodes.isOptional = true
        
        // Indicador de favorito
        let atrIsFavorite = NSAttributeDescription()
        atrIsFavorite.name = "isFavorite"
        atrIsFavorite.attributeType = .booleanAttributeType
        atrIsFavorite.isOptional = false
        atrIsFavorite.defaultValue = false
        
        entidadPersonaje.properties = [
            atrId, atrName, atrStatus, atrSpecies, atrGender, atrType,
            atrImage, atrOriginName, atrOriginUrl, atrLocName, atrLocUrl,
            atrEpisodes, atrIsFavorite
        ]
        
        // 2. Configuración de la entidad EpisodeEntity
        let entidadEpisodio = NSEntityDescription()
        entidadEpisodio.name = "EpisodeEntity"
        entidadEpisodio.managedObjectClassName = "NSManagedObject"
        
        // Atributo id (Clave interna)
        let atrEpId = NSAttributeDescription()
        atrEpId.name = "id"
        atrEpId.attributeType = .integer64AttributeType
        atrEpId.isOptional = false
        
        // Atributo name (Título del episodio)
        let atrEpName = NSAttributeDescription()
        atrEpName.name = "name"
        atrEpName.attributeType = .stringAttributeType
        atrEpName.isOptional = true
        
        // Atributo episodeCode (ej. S01E01)
        let atrEpCode = NSAttributeDescription()
        atrEpCode.name = "episodeCode"
        atrEpCode.attributeType = .stringAttributeType
        atrEpCode.isOptional = true
        
        // Atributo url (Clave primaria lógica)
        let atrEpUrl = NSAttributeDescription()
        atrEpUrl.name = "url"
        atrEpUrl.attributeType = .stringAttributeType
        atrEpUrl.isOptional = true
        
        // Atributo isWatched (Marcador de visto)
        let atrEpWatched = NSAttributeDescription()
        atrEpWatched.name = "isWatched"
        atrEpWatched.attributeType = .booleanAttributeType
        atrEpWatched.isOptional = false
        atrEpWatched.defaultValue = false
        
        entidadEpisodio.properties = [
            atrEpId, atrEpName, atrEpCode, atrEpUrl, atrEpWatched
        ]
        
        // Asociamos las entidades al modelo de CoreData
        modeloManagedObject.entities = [entidadPersonaje, entidadEpisodio]
        
        // Inicializamos el Persistent Container con el modelo creado en memoria
        contenedorPersistente = NSPersistentContainer(name: "RickAndMortyPersistenciaLocal", managedObjectModel: modeloManagedObject)
        
        contenedorPersistente.loadPersistentStores { (descripcionAlmacen, errorCarga) in
            if let error = errorCarga {
                RegistradorEstructurado.registrar(
                    mensaje: "Fallo crítico al iniciar almacenamiento local de Core Data: \(error.localizedDescription)",
                    nivel: .error
                )
                fatalError("No se pudo iniciar Core Data: \(error)")
            }
            
            RegistradorEstructurado.registrar(
                mensaje: "Core Data cargado con éxito en la ruta: \(descripcionAlmacen.url?.absoluteString ?? "Desconocida")",
                nivel: .info
            )
        }
        
        // Configuraciones de optimización del contexto principal de vistas
        contenedorPersistente.viewContext.automaticallyMergesChangesFromParent = true
        contenedorPersistente.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    /// Contexto de administración en el hilo principal para realizar operaciones de lectura y visualización.
    public var contextoPrincipal: NSManagedObjectContext {
        return contenedorPersistente.viewContext
    }
    
    /// Guarda los cambios pendientes en el contexto principal de manera síncrona y segura.
    public func guardarContexto() {
        let contexto = contextoPrincipal
        if contexto.hasChanges {
            contexto.performAndWait {
                do {
                    try contexto.save()
                    RegistradorEstructurado.registrar(
                        mensaje: "Base de datos persistida con éxito en disco.",
                        nivel: .info
                    )
                } catch {
                    RegistradorEstructurado.registrar(
                        mensaje: "Error guardando base de datos: \(error.localizedDescription)",
                        nivel: .error
                    )
                }
            }
        }
    }
}
