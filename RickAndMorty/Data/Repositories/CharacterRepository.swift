//
//  CharacterRepository.swift
//  RickAndMorty
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import CoreData
import Foundation

/// Implementación del repositorio de personajes que coordina el cliente API y el gestor de base de datos local (Core Data).
public final class RepositorioPersonajes: RepositorioPersonajesProtocol {
    
    /// Cliente de la API para llamadas remotas.
    private let clienteAPI: ClienteAPIProtocol
    /// Administrador de persistencia de Core Data.
    private let coreData: AdministradorCoreData
    
    /// Inicializador que permite inyectar dependencias (DI).
    ///
    /// - Parameters:
    ///   - clienteAPI: El cliente de red.
    ///   - coreData: El administrador de base de datos local.
    public init(
        clienteAPI: ClienteAPIProtocol,
        coreData: AdministradorCoreData = .compartido
    ) {
        self.clienteAPI = clienteAPI
        self.coreData = coreData
    }
    
    /// Obtiene personajes paginados, priorizando llamadas de red y guardándolos en caché local.
    /// Si ocurre un fallo de red (sin internet), recupera los personajes almacenados en la caché local aplicando filtros.
    public func obtenerPersonajesPaginados(
        numeroPagina: Int,
        nombreFiltro: String?,
        estadoFiltro: String?,
        especieFiltro: String?
    ) async throws -> (personajes: [PersonajeModel], totalPaginas: Int) {
        
        do {
            // 1. Intentamos obtener la información desde la red
            let (dtos, paginasTotales) = try await clienteAPI.obtenerPersonajesDeAPI(
                pagina: numeroPagina,
                nombre: nombreFiltro,
                estado: estadoFiltro,
                especie: especieFiltro
            )
            
            // 2. Guardamos o actualizamos en Core Data en un hilo seguro (background context)
            let contextoEscritura = coreData.contenedorPersistente.newBackgroundContext()
            contextoEscritura.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            
            try await contextoEscritura.perform {
                for dto in dtos {
                    // Verificamos si ya existe el personaje en la base de datos para preservar el estado de 'Favorito'
                    let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
                    consulta.predicate = NSPredicate(format: "id == %d", Int64(dto.id))
                    
                    let resultado = try contextoEscritura.fetch(consulta)
                    let personajeEntidad: NSManagedObject
                    var favoritoExistente = false
                    
                    if let entidadExistente = resultado.first {
                        personajeEntidad = entidadExistente
                        favoritoExistente = entidadExistente.value(forKey: "isFavorite") as? Bool ?? false
                    } else {
                        let entidadNueva = NSEntityDescription.entity(forEntityName: "CharacterEntity", in: contextoEscritura)!
                        personajeEntidad = NSManagedObject(entity: entidadNueva, insertInto: contextoEscritura)
                    }
                    
                    // Actualizamos todos los campos del DTO
                    personajeEntidad.setValue(Int64(dto.id), forKey: "id")
                    personajeEntidad.setValue(dto.name, forKey: "name")
                    personajeEntidad.setValue(dto.status, forKey: "status")
                    personajeEntidad.setValue(dto.species, forKey: "species")
                    personajeEntidad.setValue(dto.gender, forKey: "gender")
                    personajeEntidad.setValue(dto.type, forKey: "type")
                    personajeEntidad.setValue(dto.image, forKey: "image")
                    personajeEntidad.setValue(dto.origin.name, forKey: "originName")
                    personajeEntidad.setValue(dto.origin.url, forKey: "originUrl")
                    personajeEntidad.setValue(dto.location.name, forKey: "locName")
                    personajeEntidad.setValue(dto.location.url, forKey: "locUrl")
                    personajeEntidad.setValue(dto.episode.joined(separator: ","), forKey: "episodes")
                    personajeEntidad.setValue(favoritoExistente, forKey: "isFavorite")
                }
                
                if contextoEscritura.hasChanges {
                    try contextoEscritura.save()
                }
            }
            
            // 3. Mapeamos los DTOs a nuestro modelo de dominio indicando su estado favorito real
            var modelos = [PersonajeModel]()
            for dto in dtos {
                let esFav = try await esPersonajeFavorito(idPersonaje: dto.id)
                modelos.append(mapearDTO(dto, esFavorito: esFav))
            }
            
            return (modelos, paginasTotales)
            
        } catch {
            RegistradorEstructurado.registrar(
                mensaje: "Fallo de red en obtenerPersonajesPaginados. Usando caché local offline. Detalle: \(error.localizedDescription)",
                nivel: .advertencia
            )
            
            // 4. Si la red falla, cargamos de la caché local aplicando filtros locales en CoreData
            return try recuperarDeCacheLocal(
                nombre: nombreFiltro,
                estado: estadoFiltro,
                especie: especieFiltro
            )
        }
    }
    
    /// Obtiene todos los personajes guardados en Core Data que tienen la propiedad `isFavorite` en verdadero.
    public func obtenerPersonajesFavoritos() async throws -> [PersonajeModel] {
        let contexto = coreData.contextoPrincipal
        var modelos = [PersonajeModel]()
        
        try contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
            consulta.predicate = NSPredicate(format: "isFavorite == %@", NSNumber(value: true))
            
            let resultados = try contexto.fetch(consulta)
            modelos = resultados.compactMap { mapearEntidad($0) }
        }
        
        return modelos
    }
    
    /// Alterna el estado de favorito de un personaje en la base de datos de Core Data.
    public func alternarEstadoFavorito(delPersonaje personaje: PersonajeModel) async throws -> Bool {
        let contexto = coreData.contextoPrincipal
        var nuevoEstadoFavorito = false
        
        try contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
            consulta.predicate = NSPredicate(format: "id == %d", Int64(personaje.id))
            
            let resultados = try contexto.fetch(consulta)
            let personajeEntidad: NSManagedObject
            
            if let entidadExistente = resultados.first {
                personajeEntidad = entidadExistente
            } else {
                let entidadNueva = NSEntityDescription.entity(forEntityName: "CharacterEntity", in: contexto)!
                personajeEntidad = NSManagedObject(entity: entidadNueva, insertInto: contexto)
                
                // Si no existía, seteamos los valores mínimos para no dejar campos corruptos
                personajeEntidad.setValue(Int64(personaje.id), forKey: "id")
                personajeEntidad.setValue(personaje.nombre, forKey: "name")
                personajeEntidad.setValue(personaje.estado, forKey: "status")
                personajeEntidad.setValue(personaje.especie, forKey: "species")
                personajeEntidad.setValue(personaje.genero, forKey: "gender")
                personajeEntidad.setValue(personaje.tipo, forKey: "type")
                personajeEntidad.setValue(personaje.urlImagen, forKey: "image")
                personajeEntidad.setValue(personaje.origen.nombre, forKey: "originName")
                personajeEntidad.setValue(personaje.origen.url, forKey: "originUrl")
                personajeEntidad.setValue(personaje.ultimaUbicacion.nombre, forKey: "locName")
                personajeEntidad.setValue(personaje.ultimaUbicacion.url, forKey: "locUrl")
                personajeEntidad.setValue(personaje.urlsEpisodios.joined(separator: ","), forKey: "episodes")
            }
            
            let estadoActual = personajeEntidad.value(forKey: "isFavorite") as? Bool ?? false
            nuevoEstadoFavorito = !estadoActual
            personajeEntidad.setValue(nuevoEstadoFavorito, forKey: "isFavorite")
            
            coreData.guardarContexto()
            RegistradorEstructurado.registrar(
                mensaje: "Personaje ID: \(personaje.id) (\(personaje.nombre)) actualizado favorito -> \(nuevoEstadoFavorito)",
                nivel: .info
            )
        }
        
        return nuevoEstadoFavorito
    }
    
    /// Consulta localmente si un personaje en particular es favorito.
    public func esPersonajeFavorito(idPersonaje: Int) async throws -> Bool {
        let contexto = coreData.contextoPrincipal
        var esFav = false
        
        contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
            consulta.predicate = NSPredicate(format: "id == %d AND isFavorite == %@", Int64(idPersonaje), NSNumber(value: true))
            
            do {
                let conteo = try contexto.count(for: consulta)
                esFav = conteo > 0
            } catch {
                esFav = false
            }
        }
        
        return esFav
    }
    
    /// Obtiene un personaje individual por su identificador único.
    public func obtenerPersonajePorId(idPersonaje: Int) async throws -> PersonajeModel? {
        let contexto = coreData.contextoPrincipal
        var personaje: PersonajeModel?
        
        contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
            consulta.predicate = NSPredicate(format: "id == %d", Int64(idPersonaje))
            
            do {
                if let resultado = try contexto.fetch(consulta).first {
                    personaje = mapearEntidad(resultado)
                }
            } catch {
                personaje = nil
            }
        }
        return personaje
    }
    
    // MARK: - Métodos Privados de Utilidad y Mapeo
    
    /// Recupera información desde la caché de Core Data cuando no hay conexión disponible.
    private func recuperarDeCacheLocal(
        nombre: String?,
        estado: String?,
        especie: String?
    ) throws -> (personajes: [PersonajeModel], totalPaginas: Int) {
        let contexto = coreData.contextoPrincipal
        var personajesMapeados = [PersonajeModel]()
        
        try contexto.performAndWait {
            let consulta: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "CharacterEntity")
            
            var predicados = [NSPredicate]()
            
            if let nombre = nombre, !nombre.trimmingCharacters(in: .whitespaces).isEmpty {
                predicados.append(NSPredicate(format: "name CONTAINS[cd] %@", nombre))
            }
            if let estado = estado, !estado.isEmpty, estado.lowercased() != "todos" {
                predicados.append(NSPredicate(format: "status CONTAINS[cd] %@", estado))
            }
            if let especie = especie, !especie.trimmingCharacters(in: .whitespaces).isEmpty {
                predicados.append(NSPredicate(format: "species CONTAINS[cd] %@", especie))
            }
            
            if !predicados.isEmpty {
                consulta.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicados)
            }
            
            // Ordenamos por id
            consulta.sortDescriptors = [NSSortDescriptor(key: "id", ascending: true)]
            
            let resultados = try contexto.fetch(consulta)
            personajesMapeados = resultados.compactMap { mapearEntidad($0) }
        }
        
        // Retornamos toda la caché en una sola página ficticia
        return (personajesMapeados, 1)
    }
    
    /// Mapea un DTO de red a un modelo de dominio.
    private func mapearDTO(_ dto: PersonajeDTO, esFavorito: Bool) -> PersonajeModel {
        return PersonajeModel(
            id: dto.id,
            nombre: dto.name,
            estado: dto.status,
            especie: dto.species,
            genero: dto.gender,
            tipo: dto.type,
            urlImagen: dto.image,
            origen: UbicacionPersonaje(nombre: dto.origin.name, url: dto.origin.url),
            ultimaUbicacion: UbicacionPersonaje(nombre: dto.location.name, url: dto.location.url),
            urlsEpisodios: dto.episode,
            esFavorito: esFavorito
        )
    }
    
    /// Mapea un NSManagedObject de Core Data a un modelo de dominio.
    private func mapearEntidad(_ entidad: NSManagedObject) -> PersonajeModel? {
        guard let id = entidad.value(forKey: "id") as? Int64 else { return nil }
        
        let nombre = entidad.value(forKey: "name") as? String ?? ""
        let estado = entidad.value(forKey: "status") as? String ?? ""
        let especie = entidad.value(forKey: "species") as? String ?? ""
        let genero = entidad.value(forKey: "gender") as? String ?? ""
        let tipo = entidad.value(forKey: "type") as? String ?? ""
        let imagen = entidad.value(forKey: "image") as? String ?? ""
        
        let origenNombre = entidad.value(forKey: "originName") as? String ?? ""
        let origenUrl = entidad.value(forKey: "originUrl") as? String ?? ""
        let locNombre = entidad.value(forKey: "locName") as? String ?? ""
        let locUrl = entidad.value(forKey: "locUrl") as? String ?? ""
        
        let episodiosStr = entidad.value(forKey: "episodes") as? String ?? ""
        let urlsEpisodios = episodiosStr.isEmpty ? [] : episodiosStr.components(separatedBy: ",")
        
        let esFavorito = entidad.value(forKey: "isFavorite") as? Bool ?? false
        
        return PersonajeModel(
            id: Int(id),
            nombre: nombre,
            estado: estado,
            especie: especie,
            genero: genero,
            tipo: tipo,
            urlImagen: imagen,
            origen: UbicacionPersonaje(nombre: origenNombre, url: origenUrl),
            ultimaUbicacion: UbicacionPersonaje(nombre: locNombre, url: locUrl),
            urlsEpisodios: urlsEpisodios,
            esFavorito: esFavorito
        )
    }
}
