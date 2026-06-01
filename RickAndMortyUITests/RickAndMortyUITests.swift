//
//  RickAndMortyUITests.swift
//  RickAndMortyUITests
//
//  Created by Daniel Ortiz Millán on 29/05/26.
//

import XCTest

/// Clase que contiene las pruebas instrumentadas (UI Tests) para validar los flujos completos de navegación del usuario.
final class RickAndMortyUITests: XCTestCase {

    override func setUpWithError() throws {
        // En pruebas de interfaz de usuario es conveniente detener la ejecución ante la primera falla.
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        // Código de limpieza posterior a cada prueba.
    }

    /// Prueba un flujo completo: Inicio, Búsqueda, Navegación a Detalle y Cambio de Pestañas.
    @MainActor
    func testFlujoNavegacionCompleto() throws {
        let app = XCUIApplication()
        app.launch()
        
        // 1. Verificar que estamos en la pantalla inicial "Personajes"
        let tituloNavegacion = app.navigationBars["Personajes"]
        XCTAssertTrue(tituloNavegacion.waitForExistence(timeout: 5), "El título 'Personajes' de la barra de navegación debería aparecer.")
        
        // 2. Interactuar con la barra de búsqueda para filtrar personajes
        let campoBusqueda = app.textFields["Buscar por nombre..."]
        XCTAssertTrue(campoBusqueda.exists, "El campo de búsqueda por nombre debería existir.")
        campoBusqueda.tap()
        campoBusqueda.typeText("Rick")
        
        // Damos tiempo para que finalice el debounce y la API responda
        let primerPersonajeGrid = app.scrollViews.otherElements.buttons.firstMatch
        XCTAssertTrue(primerPersonajeGrid.waitForExistence(timeout: 8), "Deben mostrarse tarjetas de personajes tras buscar.")
        
        // 3. Navegar a la pantalla de detalle del personaje seleccionado
        primerPersonajeGrid.tap()
        
        // Verificar que entramos al detalle validando la existencia del botón de Favoritos o del botón "Ver en Mapa"
        let botonFavorito = app.buttons["Marcar como favorito"]
        XCTAssertTrue(botonFavorito.waitForExistence(timeout: 4), "Debería mostrarse la pantalla de detalle con el botón de favoritos.")
        
        let botonVerMapa = app.buttons["Ver en Mapa"]
        XCTAssertTrue(botonVerMapa.exists, "El botón 'Ver en Mapa' debería estar presente en el detalle.")
        
        // 4. Volver al catálogo de personajes
        app.navigationBars.buttons.element(boundBy: 0).tap()
        
        // 5. Cambiar a la pestaña de Mapa (Tab 3)
        let tabMap = app.tabBars.buttons["Mapa"]
        XCTAssertTrue(tabMap.exists, "El botón de la pestaña 'Mapa' debería estar presente.")
        tabMap.tap()
        
        // Verificar que el título de la pestaña ahora sea "Ubicaciones"
        let tituloMapa = app.navigationBars["Ubicaciones"]
        XCTAssertTrue(tituloMapa.waitForExistence(timeout: 4), "La barra de navegación de Ubicaciones del mapa debería mostrarse.")
        
        // 6. Cambiar a la pestaña de Favoritos (Tab 2)
        let tabFavoritos = app.tabBars.buttons["Favoritos"]
        XCTAssertTrue(tabFavoritos.exists, "El botón de la pestaña 'Favoritos' debería estar presente.")
        tabFavoritos.tap()
        
        // Verificar que estamos en la pantalla protegida (debe mostrar el texto de candado o autenticación)
        let tituloFavoritos = app.navigationBars["Favoritos"]
        XCTAssertTrue(tituloFavoritos.waitForExistence(timeout: 4), "La barra de navegación de Favoritos debería mostrarse.")
    }
}
