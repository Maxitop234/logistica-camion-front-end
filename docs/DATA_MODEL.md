# Modelo de datos del cliente

El modelo persistente del sistema está en el back-end ([`DATA_MODEL.md`](../../logistica-camion-back-end/docs/DATA_MODEL.md)). Aquí se documenta lo que vive **en el dispositivo** y cómo se mapea con la API.

## 1. Modelos de dominio ↔ recursos de la API

| Modelo Dart | Archivo | Recurso de la API | Notas |
|---|---|---|---|
| `AuthSession`, `UserRole` | `features/auth/domain/auth_session.dart` | respuesta de `POST /auth/login` | `role`: `administrador` \| `chofer` (`sysadmin` aún no tiene UI) |
| `Camion` | `features/camiones/domain/camion.dart` | `CamionResource` | FE-09 agrega `peso_bruto_vehicular_kg` |
| `Chofer` | `features/choferes/domain/chofer.dart` | `ChoferResource` | FE-09 agrega `licencia` (estado, vencimiento, documentos) |
| `RutaActiva`, `Parada` | `features/rutas/domain/ruta_activa.dart` | `Ruta` / `RutaPunto` (§4.7 de la API) | Usado por el administrador y el chofer |
| `EstadoLlenado` | `features/rutas/domain/estado_llenado.dart` | `estado_llenado` | `vacio`, `bajo`, `medio`, `alto`, `lleno`; `listoParaRecolectar` = alto o lleno |
| `GeoPunto`, `plantaTerranova` | `features/rutas/domain/planta.dart` | `PLANTA_LATITUD/LONGITUD` del back-end | La planta debería venir de la API o de la configuración (FE-11) |
| `FlotaEnVivo`, `CamionEnMapa`, `ContenedorIot` | `features/flota/domain/flota_en_vivo.dart` | `GET /gps/flota` + `GET /puntos` | Hoy los llena el simulador; FE-02 los parsea desde la API |
| `KpiDashboard`, `ItemKpi`, `KpiId` | `features/kpis/domain/kpi_dashboard.dart` | `GET /kpis/dashboard` | **Formato anterior** (métricas por KPI). FE-10 lo reemplaza por `{kpis: [{valor, meta, cumple, …}], metricas}` |
| `AlertaKpi` | `features/kpis/domain/alerta_kpi.dart` | `GET /kpis/alertas` | |
| `PuntoReciclaje`, `Sector` | `features/puntos/domain/punto_reciclaje.dart`, `sector.dart` | `PuntoResource`, `SectorResource` (§3.5 de la API del back-end) | `PuntoReciclaje.sinMedicion` = `estado_llenado` y `porcentaje_llenado` en `null` (nunca medido, ADR-0013); `sectorId` = `sector_id`. `Sector.etiqueta` = nombre y días de recolección |
| (nuevo) `Dispositivo`, `LecturaIot` | `features/sensores/domain/` | §4.3 y §4.4 | FE-06 |
| (nuevo) `DispositivoMovil` | `features/gps/domain/` | §4.5 | FE-07 |
| (nuevo) `ConsumoComunicacion` | `features/comunicaciones/domain/` | §4.6 | FE-08 |
| (nuevo) `Licencia` | `features/choferes/domain/licencia.dart` | §4.1 | FE-09 |

## 2. Base local Drift (`lib/core/database/app_database.dart`)

### `CachedRoutes`
| Columna | Tipo | Uso |
|---|---|---|
| `rutaId` | int | id de la ruta |
| `fechaProgramada` | text | `AAAA-MM-DD` |
| `payload` | text | JSON completo de la ruta tal como llegó de la API |
| `guardadaEn` | dateTime | Para mostrar desde cuándo está en caché |

### `PendingCollectionsOutbox`
| Columna | Tipo | Uso |
|---|---|---|
| `syncUuid` | text | UUID v4, clave de idempotencia en la API |
| `rutaId`, `puntoId` | int | Parada recolectada |
| `collectedAt` | dateTime | Hora local real de la recolección (se envía en UTC) |
| `observaciones` | text null | Comentario del chofer |
| `intentos`, `ultimoError` | int, text null | Diagnóstico de la sincronización |
| (FE-03) `nivelObservado` | text null | Nivel que vio el chofer al llegar (para KPI-04). **Requiere una migración de esquema de Drift** |

Pendiente (FE-03): una cola `PendingGpsPings` para guardar las posiciones capturadas sin señal y enviarlas en lote (máximo 100 por petición).

## 3. SharedPreferences

| Clave | Contenido | Dónde |
|---|---|---|
| `auth_role`, `auth_email`, `auth_nombre` y banderas `auth_*` | Sesión (sin el token) | `auth_notifier.dart` |
| `auth_token` (almacenamiento seguro, no SharedPreferences) | Token de sesión; solo se lee de SharedPreferences para migrar el de la 1.2.0 | `almacen_sesion.dart` (ADR-0009) |
| `theme_mode` | `light` \| `dark` \| `system` | `theme_mode_notifier.dart` |
| `zoom_menu`, `zoom_contenido` | Niveles de zoom | `zoom_providers.dart` |
| `mapa_lista` | Pestaña de la lista del mapa (camiones o contenedores) | `lista_mapa_notifier.dart` |
| `kpis_visibles`, `kpi_alertas_visible`, `kpi_alertas_revisadas` | Preferencias del tablero | `kpis_notifier.dart`, `alertas_notifier.dart` |
| (FE-03) `device_id` | UUID de instalación para `X-Device-Id` | nuevo |

## Cola offline: cargas de combustible

Drift versión 3: `pending_collections` suma `tipo` (`recoleccion` | `combustible`) y `datos` (JSON). Las cargas usan la misma cola (dueño, reintentos y fallidas) y se envían a `POST /chofer/cargas-combustible`.

## Puntos en ruta

`PuntoReciclaje.enRuta` (`en_ruta` de la API). En el mapa del admin cada chofer tiene un color (`core/theme/colores_chofer.dart`) y un número; el detalle y el sensor quedan bloqueados mientras dure.

## Posiciones GPS pendientes

Drift versión 4: tabla `pending_pings` (`ping_uuid`, `user_id`, `capturado_en`, `payload`). Las posiciones sin confirmar se retoman al abrir la app con la misma cuenta (máximo 2000).
