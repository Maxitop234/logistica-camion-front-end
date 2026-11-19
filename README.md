# EcoRuta Temuco — Cliente Flutter (panel web + app del chofer)

Aplicación multiplataforma de **EcoRuta Temuco**, la plataforma de gestión logística de **Somos Terranova** para la recolección de residuos reciclables en Temuco y Padre Las Casas. Una sola base de código Flutter cubre:

- el **panel del administrador** (web y móvil, responsivo): flota en vivo, puntos de reciclaje, sensores, rutas, choferes y licencias, KPI;
- la **app del chofer** (Android/iOS): ruta del día, transmisión GPS, registro de recolecciones con o sin señal.

Equipo de desarrollo: Maximiliano González y Nelson Ponce.

> API REST (repositorio hermano): [`../logistica-camion-back-end`](../logistica-camion-back-end). Allí está el **índice general de tareas** de ambos repos: [`../logistica-camion-back-end/tasks/README.md`](../logistica-camion-back-end/tasks/README.md).

---

## 1. Objetivo del programa

Somos Terranova planifica sus rutas a mano, y sus camiones arrendados visitan puntos con días fijos aunque estén vacíos. EcoRuta:

1. genera la ruta diaria **solo con los puntos que están `alto` o `lleno`**, según los sensores ESP32 o el ajuste manual;
2. muestra la **flota en tiempo real** con el GPS del teléfono del chofer (≤ 30 s de latencia), porque a los camiones arrendados no se les puede instalar hardware;
3. registra cada recolección en terreno **aunque no haya señal**, y la sincroniza sin duplicados;
4. entrega **KPI medidos contra metas** para gestionar la operación.

Este repositorio implementa las interfaces de usuario de esos objetivos. Las reglas de negocio viven en la API.

## 2. Estado actual

| Área | Estado |
|---|---|
| Login con redirección por rol, tema claro/oscuro, shell responsivo con zoom | ✅ |
| Camiones y choferes (CRUD contra la API real) | ✅ (falta licencia documental, FE-09) |
| App del chofer: ruta en caché (Drift), outbox offline, registro de recolección | ✅ en el cliente; la API aún no expone esos endpoints (BE-11) |
| Mapa | ⚠️ **esquemático dibujado** (`EcoSchematicMap`); se reemplaza por OpenStreetMap (FE-01) |
| Flota en vivo | ⚠️ **simulada** (`FleetMapPollingNotifier`) → FE-02 |
| GPS del chofer | ⚠️ **simulado** (`LocationBroadcasterNotifier`) → FE-03 |
| Rutas y KPI | ⚠️ llaman a la API y **caen a datos de ejemplo** si responden 404 → FE-04 |
| Puntos, sensores, administración de GPS, comunicaciones | ⏳ Sin pantallas (FE-05 a FE-08) |

Regla del proyecto: **la demo final no puede tener datos simulados.** Las tareas P0 de [`tasks/`](tasks/README.md) eliminan cada simulación.

## 3. Arquitectura del sistema

```mermaid
flowchart LR
    subgraph App["Este repo · Flutter"]
        UI["presentation<br/>pantallas y widgets"]
        APPL["application<br/>Notifiers Riverpod"]
        DATA["data<br/>repositorios + ApiClient"]
        DRIFT[("Drift / SQLite<br/>caché de ruta + outbox")]
        PREFS[("SharedPreferences<br/>sesión y preferencias")]
        UI --> APPL --> DATA
        APPL --> DRIFT
        APPL --> PREFS
    end
    API["API Laravel /api/v1<br/>(repo back-end)"]
    OSM["Teselas OpenStreetMap"]
    GPS["GPS del teléfono<br/>(geolocator)"]
    DATA -- "HTTPS JSON + Bearer" --> API
    UI -. "flutter_map" .-> OSM
    APPL --> GPS
```

- **Organización por funcionalidad** (`lib/features/<feature>/{domain,data,application,presentation}`) y núcleo compartido en `lib/core/`.
- **Estado:** Riverpod 3 (`Notifier` y `AsyncNotifier`). **Persistencia local:** Drift (SQLite; en web, `sqlite3.wasm` + worker) y SharedPreferences.
- **Tiempo real:** polling HTTP de 10–15 s, con los timers cancelados en `ref.onDispose`.
- **Mapas:** OpenStreetMap con `flutter_map` ([ADR-0005](docs/ADR/0005-flutter-map-con-openstreetmap.md), propuesta), en reemplazo de `google_maps_flutter`.

El detalle está en [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), y la arquitectura completa del sistema en [`../logistica-camion-back-end/docs/ARCHITECTURE.md`](../logistica-camion-back-end/docs/ARCHITECTURE.md).

## 4. Estructura del repositorio

```text
logistica_camion_front_end/
├── AGENTS.md                  # Reglas para agentes de IA
├── CLAUDE.md                  # Hace que Claude Code cargue AGENTS.md
├── README.md
├── .env.example               # Variables para --dart-define-from-file
├── lib/
│   ├── main.dart              # ProviderScope, tema, escala base, AuthGate
│   ├── core/
│   │   ├── api/               # ApiClient (Bearer, errores, descargas)
│   │   ├── config/            # AppConfig (API_BASE_URL, …)
│   │   ├── database/          # Drift: CachedRoutes, PendingCollectionsOutbox
│   │   ├── export/            # Guardar archivos (io / web)
│   │   ├── format/            # Formatos de fecha, número y distancia
│   │   ├── theme/             # Paleta, ThemeData, modo claro/oscuro
│   │   ├── widgets/           # EcoCard, gráficos, mapa esquemático (por reemplazar), shell responsivo
│   │   └── zoom/              # Zoom de menú y contenido (web/escritorio)
│   └── features/
│       ├── auth/              # Login, sesión, rol
│       ├── admin/             # Shell del administrador
│       ├── camiones/          # CRUD de camiones
│       ├── choferes/          # CRUD de choferes (+ licencias, FE-09)
│       ├── flota/             # Flota en vivo (simulada → FE-02)
│       ├── rutas/             # Generador y listado de rutas (ejemplo → FE-04, FE-11)
│       ├── kpis/              # Tablero, alertas, exportación (ejemplo → FE-04, FE-10)
│       ├── driver/            # App del chofer: ruta activa, GPS, recolección, outbox
│       └── settings/          # Configuración (tema)
├── test/                      # Pruebas de widgets, dominio y visuales (celular y escritorio)
├── tool/                      # drift_worker.dart, generador de íconos
├── web/                       # index.html, sqlite3.wasm, worker de Drift
├── android/ · ios/ · linux/   # Plataformas
├── docs/
│   ├── API.md                 # Endpoints que consume el cliente y su estado
│   ├── ARCHITECTURE.md        # Capas, estado, offline, navegación, simulaciones a eliminar
│   ├── DATA_MODEL.md          # Modelos de dominio, tablas Drift, claves de preferencias
│   ├── ROADMAP.md             # Plan del cliente hasta la entrega final
│   ├── SECURITY.md            # Token, permisos, datos personales en el dispositivo
│   ├── diseno.md              # Guía visual (paleta, componentes, zoom, accesibilidad)
│   └── ADR/                   # Decisiones de arquitectura del cliente
└── tasks/                     # Tareas FE-xx + índice del cliente
```

## 5. Puesta en marcha

Requisitos: Flutter estable con Dart ≥ 3.13 y la API corriendo (ver el README del back-end).

```bash
cp .env.example .env
```

```bash
flutter pub get
```

```bash
dart run build_runner build --delete-conflicting-outputs
```

Web (panel del administrador):

```bash
flutter run -d chrome --dart-define-from-file=.env
```

Emulador Android (la API del equipo anfitrión se ve como `10.0.2.2`):

```bash
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2
```

Si tu versión de Flutter no acepta `.env` en `--dart-define-from-file`, pasa cada variable con `--dart-define=CLAVE=valor`.

**Cuentas de desarrollo:** las crea el seeder del back-end (`admin@ecoruta.test`, `chofer1@ecoruta.test`, …).

## 6. Comandos frecuentes

| Acción | Comando |
|---|---|
| Análisis estático | `flutter analyze` |
| Todas las pruebas | `flutter test` |
| Una prueba | `flutter test test/features/camiones/camiones_screen_test.dart` |
| Formatear | `dart format lib/ test/` |
| Regenerar código (Drift, Riverpod) | `dart run build_runner build --delete-conflicting-outputs` |
| Build web | `flutter build web --dart-define-from-file=.env` |
| APK para pruebas en terreno | `flutter build apk --release --dart-define-from-file=.env` |

## 7. Documentación

- [Endpoints consumidos](docs/API.md) · contrato completo en [`../logistica-camion-back-end/docs/API.md`](../logistica-camion-back-end/docs/API.md)
- [Arquitectura del cliente](docs/ARCHITECTURE.md)
- [Modelo de datos del cliente](docs/DATA_MODEL.md)
- [Hoja de ruta](docs/ROADMAP.md)
- [Seguridad](docs/SECURITY.md)
- [Guía de diseño visual](docs/diseno.md)
- [Decisiones de arquitectura (ADR)](docs/ADR/README.md)
- [Tareas del cliente](tasks/README.md)

## 8. Desarrollo con agentes de IA

1. El agente lee [`AGENTS.md`](AGENTS.md); Claude Code lo carga a través de `CLAUDE.md`.
2. Toma una tarea `FE-xx` de [`tasks/`](tasks/README.md) cuyas dependencias (incluidas las `BE-xx` del back-end) estén `Hecha`.
3. Implementa, prueba y actualiza `docs/` y el estado de la tarea en ambos índices.

Ejemplo: *"Ejecuta `tasks/FE-01-mapa-openstreetmap.md` siguiendo AGENTS.md"*.

## 9. Convenciones de Git

Ramas `feature/<tarea>-<descripcion>` hacia `develop`; commits en español con Conventional Commits, siguiendo el historial: `feat(frontend): …`, `test(frontend): …`, `docs(frontend): …`.
