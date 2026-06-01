//
//  RickAndMortyApp.swift
//  RickAndMorty
//
//  Created by daniel ortiz millan on 29/05/26.
//

import SwiftUI

@main
struct RickAndMortyApp: App {
    
    /// Inicializador de la aplicación. Configura e inyecta las dependencias del Service Locator.
    init() {
        configurarInyeccionDeDependencias()
        
        RegistradorEstructurado.registrar(
            mensaje: "Aplicación Rick & Morty iniciada y dependencias registradas correctamente.",
            nivel: .info
        )
    }
    
    var body: some Scene {
        WindowGroup {
            // Establecemos el contenedor de tabs como la raíz del proyecto
            VistaPrincipalTabs()
        }
    }
    
    // MARK: - Registro de Dependencias (DI Setup)
    
    /// Registra todas las clases concretas en el contenedor central de dependencias para su posterior resolución.
    private func configurarInyeccionDeDependencias() {
        let contenedor = ContenedorDependencias.compartido
        
        // 1. Instancias básicas
        let clienteAPIConcreto = ClienteAPI()
        let administradorCoreDataConcreto = AdministradorCoreData.compartido
        
        // Registramos el cliente de red
        contenedor.registrar(ClienteAPIProtocol.self) {
            clienteAPIConcreto
        }
        
        // Registramos el manejador de base de datos local
        contenedor.registrar(AdministradorCoreData.self) {
            administradorCoreDataConcreto
        }
        
        // 2. Repositorios de datos
        contenedor.registrar(RepositorioPersonajesProtocol.self) {
            RepositorioPersonajes(
                clienteAPI: clienteAPIConcreto,
                coreData: administradorCoreDataConcreto
            )
        }
        
        contenedor.registrar(RepositorioEpisodiosProtocol.self) {
            RepositorioEpisodios(
                clienteAPI: clienteAPIConcreto,
                coreData: administradorCoreDataConcreto
            )
        }
        
        // 3. Servicios del Sistema (Biometría)
        contenedor.registrar(ServicioAutenticacionBiometricaProtocol.self) {
            ServicioAutenticacionBiometrica()
        }
    }
}
