# Rick & Morty - Explorador de Personajes

Una app iOS que te deja explorar el universo de Rick and Morty: busca personajes, guárdalos como favoritos, lleva el control de qué episodios has visto y ubícalos en un mapa. Todo con la [Rick and Morty API](https://rickandmortyapi.com).

## Lo que necesitas para correrla

- Xcode 16.4+ (o más nuevo)
- iOS 18.0+
- Swift 5.0+
- Una cuenta de Apple Developer si la quieres probar en un iPhone físico (para Face ID)

## Cómo empezar

```bash
git clone <repo-url>
cd RickAndMorty
open RickAndMorty.xcodeproj
```

Selecciona un simulador o tu iPhone, y dale `Cmd + R`.

**Sobre la biometría:** En el simulador no hay Face ID real, así que la app lo salta y te deja pasar. Si quieres probarlo, ve a `Hardware > Face ID > Enrolled` en el simulador.

## Cómo está construida

| Capa | Qué usa |
|------|---------|
| UI | SwiftUI — todo el layout con vistas declarativas |
| Patrón | MVVM con repositorios |
| Async | `async/await` y `withThrowingTaskGroup` para descargas paralelas |
| Base de datos | Core Data — pero sin archivo `.xcdatamodeld`, todo se configura en código |
| Mapas | MapKit — nada de Google Maps, todo nativo |
| Biometría | LocalAuthentication — Face ID o código del iPhone |
| Logs | OSLog con un wrapper que pusimos para tener 4 niveles |
| DI | Un Service Locator casero con property wrapper `@Inyectado` |
| Tests | `XCTest` para UI, el framework nuevo `Testing` para las unitarias |

### Dependencias externas

Cero, cero, cero. Todo es de Apple. No hay CocoaPods, SPM ni Carthage. Descargas, abres, compilas.

## Cómo está organizado el código

```
RickAndMorty.app
├── Domain/                           → Modelos y protocolos
│   ├── Models.swift                  → PersonajeModel, EpisodioModel, coordenadas
│   └── RepositoryInterfaces.swift    → Contratos de los repos
├── Data/                             → La fuente de datos
│   ├── Network/
│   │   └── APIClient.swift           → Cliente HTTP, DTOs, errores de red
│   ├── Local/
│   │   └── CoreDataManager.swift     → Core Data configurado a mano
│   └── Repositories/
│       ├── CharacterRepository.swift → Personajes: API + Core Data con caída offline
│       └── EpisodeRepository.swift   → Episodios: caché local primero, red después
├── Services/                         → Cosas del sistema
│   ├── BiometricAuthService.swift    → Face ID / Touch ID
│   └── StructuredLogger.swift        → Logs bonitos con OSLog
├── DI/
│   └── Resolver.swift                → El contenedor de dependencias + @Inyectado
├── Helpers/
│   ├── ImageCache.swift              → Caché de imágenes en memoria (NSCache)
│   └── MotionDetector.swift          → Detectar cuando agitas el teléfono
├── Presentation/
│   ├── ViewModels/
│   │   ├── CharacterListViewModel.swift
│   │   ├── CharacterDetailViewModel.swift
│   │   ├── FavoritesViewModel.swift
│   │   └── LocationMapViewModel.swift
│   └── Views/
│       ├── MainTabView.swift         → 3 pestañas: Personajes, Favoritos, Mapa
│       ├── CharacterListView.swift   → Grid, filtros, scroll infinito
│       ├── CharacterDetailView.swift   → Info del personaje, mapa, episodios
│       ├── FavoritesView.swift       → Favoritos, protegidos con Face ID
│       └── LocationMapView.swift     → Mapa con todos los pines
└── RickAndMortyApp.swift             → Punto de entrada + registro de dependencias
```

## Lo que hace la app

### Pantalla principal — Listado de personajes
- Una cuadrícula de dos columnas con scroll infinito
- Baja para refrescar (pull-to-refresh)
- Puedes filtrar por nombre (con 400ms de espera mientras escribes), por especie y por estado (Vivo / Muerto / Desconocido)
- Si no hay resultados o hay un error, te avisa con un mensaje y un botón para reintentar
- Si agitas el teléfono, te muestra un personaje al azar

### Detalle del personaje
- La foto del personaje grande, su género, especie, estado y ubicación
- Un mapita chiquito con su ubicación (simulada, obviamente), y un botón para verlo en grande
- La lista de episodios donde aparece, con un check para marcar los que ya viste
- Un corazoncito para agregarlo a favoritos (se guarda aunque cierres la app)

### Favoritos
- Para verlos tienes que pasar por Face ID o poner el código del teléfono
- Una vez adentro, ves la misma cuadrícula que en el listado
- Si marcas o desmarcas un favorito desde el detalle, se actualiza solo

### Mapa de ubicaciones
- Todos los personajes que has cargado aparecen como pines en un mapa
- Las coordenadas son falsas pero consistentes: se generan a partir del nombre del lugar y el ID del personaje
- Tocas un pin y te aparece una tarjetita con el nombre, y puedes ir al detalle

### Sin conexión a internet
- Si no hay internet, la app usa lo que tenga guardado en Core Data
- Los filtros siguen funcionando porque se aplican directamente en la base de datos local

## Sobre los logs

La app es medio parlanchina: cada cosa que pasa la registra con `RegistradorEstructurado`.

| Nivel | Para qué |
|-------|----------|
| `🔍 DEPURACIÓN` | Cosas finas: cuándo se crean los ViewModels, cuándo se usa caché |
| `ℹ️ INFO` | Flujo normal: página cargada, episodio descargado, etc. |
| `⚠️ ADVERTENCIA` | Algo no salió como esperábamos pero no es crítico |
| `🚨 ERROR` | Algo se rompió: error de red, fallo en Core Data, Face ID falló |

Para verlos en Xcode: filtra la consola con `subsystem: com.pruebatecnica.RickAndMorty`.

## Cómo se manejan los errores

Los errores de red (`ErrorDeRed`) tienen 5 sabores distintos:

- `errorDeConexion` — no hay internet, el DNS falló, etc.
- `urlInvalida` — la URL que armamos está mal
- `respuestaInvalida` — el servidor respondió con algo raro (código HTTP no 200)
- `datosVacios` — el servidor respondió bien pero sin datos
- `errorDeDecodificacion` — el JSON no se pudo convertir a nuestros modelos

Cada uno tiene su propio mensaje en español y se loguea con el nivel adecuado. En la UI, si algo falla, aparece un botón de "Reintentar".

## SwiftLint

El proyecto trae SwiftLint configurado. Se ejecuta solo cada vez que compilas (es una Build Phase).

Si no lo tienes:
```bash
brew install swiftlint
```

La configuración está en `.swiftlint.yml` y está pensada para no ser demasiado estricta con SwiftUI (las closures largas y los trailing closures son normales en SwiftUI, así que los tenemos deshabilitados). También detecta si alguien usa `print()` y le recuerda que use `RegistradorEstructurado`.

## Pruebas

### Unitarias (7 pruebas)

Selecciona el esquema `RickAndMortyTests` y `Cmd + U`.

Lo que prueban:
- Que la carga de personajes funciona y que cuando falla, se captura el error
- Que el personaje aleatorio funciona
- Que marcar/desmarcar favorito persiste
- Que la descarga paralela de episodios con `withThrowingTaskGroup` trae todos
- Que Face ID funciona y que también se maneja cuando falla

Todo con mocks, obviamente.

### UI tests (1 flujo completo)

Selecciona el esquema `RickAndMortyUITests` y `Cmd + U`.

Hace este recorrido: abre la app → busca "Rick" → toca un personaje → verifica que están los botones de favorito y mapa → vuelve → va al mapa → va a favoritos. Todo sin intervención humana.

## Lo que falta / se podría mejorar

- [ ] Localización con archivos `.xcstrings`
- [x] ~~SwiftLint / SwiftFormat~~ ✅
- [x] ~~Image caching~~ ✅ (ya tenemos `CacheImagenes`)
- [ ] Detección de conectividad con `NWPathMonitor`
- [ ] Widgets para la pantalla de inicio
- [ ] Versión para WatchOS (para ver personajes desde el reloj)
- [ ] Mejor layout en iPad con `NavigationSplitView`
- [ ] CI/CD con GitHub Actions para que los tests corran solos
