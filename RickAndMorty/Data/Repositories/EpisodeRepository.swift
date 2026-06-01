//
//  EpisodeRepository.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import CoreData
import Foundation

/// Implementación del repositorio de episodios que administra los metadatos de los capítulos y su estado local de "visto" o reproducido.
public final class RepositorioEpisodios: RepositorioEpisodiosProtocol {
    
    /// Cliente de red de la API.
    private let clienteAPI: ClienteAPIProtocol
    /// Gestor de persistencia de Core Data.
    private let coreData: AdministradorCoreData
    
    /// Inicializador que permite inyectar dependencias.
    public init(
        clienteAPI: ClienteAPIProtocol,
        coreData: AdministradorCoreData = .compartido
    ) {
        self.clienteAPI = clienteAPI
        self.coreData = coreData
    }
    
    /// Obtiene los detalles de un episodio. Si ya está guardado localmente en caché, devuelve el resultado guardado
    /// evitando una llamada HTTP innecesaria. Si no, lo descarga y lo persiste localmente.
    public func obtenerDetallesEpisodio(desdeUrl urlEpisodio: String) async throws -> EpisodioModel {
        let contexto = coreData.contextoPrincipal
        
        // 1. Buscamos primero en la base de datos local
        var episodioLocal: EpisodioModel?
        contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "EpisodeEntity")
            consulta.predicate = NSPredicate(format: "url == %@", urlEpisodio)
            
            do {
                if let entidad = try contexto.fetch(consulta).first {
                    episodioLocal = mapearEntidad(entidad)
                }
            } catch {
                episodioLocal = nil
            }
        }
        
        if let cache = episodioLocal {
            RegistradorEstructurado.registrar(
                mensaje: "Detalles del episodio cargados desde caché local para URL: \(urlEpisodio)",
                level: .depuracion
            )
            return cache
        }
        
        // 2. Si no se encuentra en caché, se descarga desde la API
        RegistradorEstructurado.registrar(
            mensaje: "Episodio no encontrado en caché. Descargando de red: \(urlEpisodio)",
            nivel: .info
        )
        
        let dto = try await clienteAPI.obtenerEpisodioDeAPI(desdeUrl: urlEpisodio)
        
        // 3. Persistimos el episodio descargado en Core Data
        let contextoEscritura = coreData.contenedorPersistente.newBackgroundContext()
        contextoEscritura.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        try await contextoEscritura.perform {
            let entidadNueva = NSEntityDescription.entity(forEntityName: "EpisodeEntity", in: contextoEscritura)!
            let episodioObjeto = NSManagedObject(entity: entidadNueva, insertInto: contextoEscritura)
            
            episodioObjeto.setValue(Int64(dto.id), forKey: "id")
            episodioObjeto.setValue(dto.name, forKey: "name")
            episodioObjeto.setValue(dto.episode, forKey: "episodeCode")
            episodioObjeto.setValue(dto.url, forKey: "url")
            episodioObjeto.setValue(false, forKey: "isWatched") // Por defecto falso
            
            try contextoEscritura.save()
        }
        
        // 4. Retornamos el nuevo modelo de dominio
        return EpisodioModel(
            id: dto.id,
            nombre: dto.name,
            codigoEpisodio: dto.episode,
            url: dto.url,
            fueVisto: false
        )
    }
    
    /// Alterna el estado de "visto" (watched) de un episodio específico.
    public func alternarEstadoEpisodioVisto(urlEpisodio: String) async throws -> Bool {
        let contexto = coreData.contextoPrincipal
        var nuevoEstadoVisto = false
        
        try contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "EpisodeEntity")
            consulta.predicate = NSPredicate(format: "url == %@", urlEpisodio)
            
            let resultados = try contexto.fetch(consulta)
            let entidadEpisodio: NSManagedObject
            
            if let existente = resultados.first {
                entidadEpisodio = existente
            } else {
                // Caso atípico: se marca visto sin haber descargado detalles.
                // Creamos un shell con datos vacíos e ID generado a partir del hash de la URL
                let entidadNueva = NSEntityDescription.entity(forEntityName: "EpisodeEntity", in: contexto)!
                entidadEpisodio = NSManagedObject(entity: entidadNueva, insertInto: contexto)
                entidadEpisodio.setValue(Int64(urlEpisodio.hashValue), forKey: "id")
                entidadEpisodio.setValue("Episodio", forKey: "name")
                entidadEpisodio.setValue("S??E??", forKey: "episodeCode")
                entidadEpisodio.setValue(urlEpisodio, forKey: "url")
            }
            
            let estadoActual = entidadEpisodio.value(forKey: "isWatched") as? Bool ?? false
            nuevoEstadoVisto = !estadoActual
            entidadEpisodio.setValue(nuevoEstadoVisto, forKey: "isWatched")
            
            coreData.guardarContexto()
            RegistradorEstructurado.registrar(
                mensaje: "Episodio URL: \(urlEpisodio) cambiado visto -> \(nuevoEstadoVisto)",
                nivel: .info
            )
        }
        
        return nuevoEstadoVisto
    }
    
    /// Consulta si un episodio específico ya fue marcado como visto en Core Data.
    public func esEpisodioVisto(urlEpisodio: String) async throws -> Bool {
        let contexto = coreData.contextoPrincipal
        var esVisto = false
        
        contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "EpisodeEntity")
            consulta.predicate = NSPredicate(format: "url == %@ AND isWatched == %@", urlEpisodio, NSNumber(value: true))
            
            do {
                let conteo = try contexto.count(for: consulta)
                esVisto = conteo > 0
            } catch {
                esVisto = false
            }
        }
        
        return esVisto
    }
    
    // MARK: - Helper de Mapeo
    
    /// Mapea un NSManagedObject a un modelo de dominio de tipo EpisodioModel.
    private func mapearEntidad(_ entidad: NSManagedObject) -> EpisodioModel? {
        guard let id = entidad.value(forKey: "id") as? Int64,
              let url = entidad.value(forKey: "url") as? String else { return nil }
        
        let nombre = entidad.value(forKey: "name") as? String ?? ""
        let codigo = entidad.value(forKey: "episodeCode") as? String ?? ""
        let isWatched = entidad.value(forKey: "isWatched") as? Bool ?? false
        
        return EpisodioModel(
            id: Int(id),
            nombre: nombre,
            codigoEpisodio: codigo,
            url: url,
            fueVisto: isWatched
        )
    }
}

// Extensión temporal para facilitar logs de nivel depuración
extension RegistradorEstructurado {
    static func registrar(mensaje: String, level: NivelRegistro) {
        registrar(mensaje: mensaje, nivel: level)
    }
}
