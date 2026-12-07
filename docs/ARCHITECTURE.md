# Arquitectura del cliente Flutter

La arquitectura del sistema completo (API, base de datos, OSRM, nodo IoT y despliegue) está en [`../../logistica-camion-back-end/docs/ARCHITECTURE.md`](../../logistica-camion-back-end/docs/ARCHITECTURE.md). Este documento describe **cómo está construido el cliente**.

## 1. Vista general

```mermaid
flowchart TB
    main["main.dart<br/>ProviderScope · MaterialApp · EcoRootScale · AuthGate"]
    main --> gate{"AuthGate<br/>rol de la sesión"}
    gate -- administrador --> admin["AdminShellScreen<br/>ResponsiveShellScaffold"]
    gate -- chofer --> driver["DriverShellScreen<br/>ResponsiveShellScaffold"]
    gate -- sin sesión --> login["LoginScreen"]
    admin --> s1["Mapa (flota)"] & s2["Rutas"] & s3["KPI"] & s4["Camiones"] & s5["Choferes"]
    admin -.-> n1["(FE-05) Puntos"] & n2["(FE-06) Sensores"] & n3["(FE-07) GPS"] & n4["(FE-08) Comunicaciones"]
    driver --> d1["Mi ruta"] & d2["Recolección"]
```

## 2. Capas por funcionalidad

Cada carpeta de `lib/features/<feature>/` sigue la misma división:

| Capa | Responsabilidad | Ejemplo |
|---|---|---|
| `domain/` | Modelos inmutables, enums y reglas puras, con `fromJson` | `ruta_activa.dart`, `estado_llenado.dart` |
| `data/` | Repositorios que hablan con la API (`ApiClient`) o con Drift | `rutas_repository.dart` |
| `application/` | `Notifier` o `AsyncNotifier` de Riverpod: estado de pantalla, polling, sincronización | `ruta_activa_notifier.dart`, `sync_outbox_service.dart` |
| `presentation/` | Pantallas y widgets; solo leen providers y el tema | `rutas_section.dart` |

`lib/core/` contiene lo transversal: `api/` (cliente HTTP), `config/` (`AppConfig`), `database/` (Drift), `theme/`, `widgets/`, `zoom/`, `format/` y `export/`.

## 3. Estado y dependencias (Riverpod)

- Providers de infraestructura en `lib/core/providers.dart` (`httpClientProvider`, `sharedPreferencesProvider`, base de datos). En las pruebas se sobrescriben (`MockClient`, Drift en memoria).
- `authProvider` mantiene la sesión (token, rol, correo, nombre): el token va en almacenamiento seguro (`almacenSesionProvider`, ADR-0009) y el resto en SharedPreferences.
- `apiClientProvider` inyecta el token y cierra la sesión ante un 401.
- Los notifiers con timers (polling, GPS) son `autoDispose` y cancelan el timer en `ref.onDispose` ([ADR-0003](ADR/0003-riverpod-para-estado.md)).

## 4. Offline-first del chofer

```mermaid
sequenceDiagram
    participant UI as Recolección (UI)
    participant N as RutaActivaNotifier
    participant DB as Drift
    participant S as SyncOutboxService
    participant API as API
    UI->>N: marcar punto vaciado
    N->>DB: INSERT PendingCollectionsOutbox (sync_uuid, punto, hora)
    N-->>UI: estado optimista (parada recolectada)
    S->>DB: leer pendientes
    S->>API: POST /rutas/{id}/sincronizar-lote
    alt 2xx
        S->>DB: borrar enviados
    else error o sin red
        S->>DB: intentos++ y ultimoError
    end
```

- La ruta del día se guarda en `CachedRoutes` para abrirla sin señal.
- El outbox se vacía al recuperar la conexión, al abrir la app y por acción manual.
- Ver [ADR-0004](ADR/0004-drift-para-cache-y-outbox-offline.md) y el ADR-0008 del back-end (idempotencia por `sync_uuid`).

## 5. Navegación y diseño responsivo

`ResponsiveShellScaffold` elige el patrón con `LayoutBuilder`: riel lateral desde 850 px (extendido desde 1080 px) y barra inferior en celular. Incluye el zoom independiente de menú y contenido en web y escritorio. Los detalles visuales están en [`diseno.md`](diseno.md).

## 6. Componentes simulados que hay que eliminar

| Componente | Archivo | Qué simula | Reemplazo | Tarea |
|---|---|---|---|---|
| `EcoSchematicMap` | `lib/core/widgets/eco_schematic_map.dart` | Mapa dibujado a mano (calles, río), sin teselas | `flutter_map` + OSM | FE-01 |
| `FleetMapPollingNotifier` | `lib/features/flota/application/fleet_map_polling_notifier.dart` | Camiones que avanzan por recorridos fijos y contenedores que se llenan solos | Polling de `GET /gps/flota` y `GET /puntos` | FE-02 |
| `LocationBroadcasterNotifier` | `lib/features/driver/application/location_broadcaster_notifier.dart` | Posición interpolada entre paradas | `geolocator` + `POST /gps/ping` | FE-03 |
| `RutasEjemplo` | `lib/features/rutas/data/rutas_ejemplo.dart` | Puntos y rutas de ejemplo cuando la API responde 404 | Solo la API | FE-04 |
| `kpiDashboardEjemplo` | `lib/features/kpis/data/kpis_ejemplo.dart` | Tablero inventado cuando la API responde 404 | Solo la API | FE-04 |
| `ConOrigen.esEjemplo` | `lib/features/rutas/data/rutas_repository.dart` | Marca interna del origen de los datos | Eliminar | FE-04 |

## 7. Plataformas

| Plataforma | Uso | Notas |
|---|---|---|
| Web | Panel del administrador | Drift con `sqlite3.wasm` y `drift_worker.js` (`tool/drift_worker.dart`) |
| Android | App del chofer (y panel móvil) | Falta declarar `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_BACKGROUND_LOCATION` y el servicio en primer plano (FE-03, FE-12) |
| iOS | App del chofer | Faltan `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription` y `UIBackgroundModes: location` (FE-03) |
| Linux | Desarrollo | Sin uso en producción |

## 8. Pruebas

- `test/core/`: cliente HTTP (con `MockClient`), Drift, tema (contraste), zoom y shell.
- `test/features/`: flujo de login, pantallas por funcionalidad y dominio de rutas.
- `test/visual_views_test.dart` + `test/support/visual_harness.dart`: cada vista en celular (360 px) y escritorio, sin desbordes y con objetivos táctiles ≥ 48 px.
- Las pruebas que hoy dependen de datos simulados (flota, rutas y KPI de ejemplo) se reescriben con `MockClient` en FE-13.
