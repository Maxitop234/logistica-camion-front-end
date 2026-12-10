# API consumida por el cliente

Resumen de **qué endpoints usa la app, desde dónde y en qué estado están**. El contrato completo (campos, validaciones, códigos) está en [`../../logistica-camion-back-end/docs/API.md`](../../logistica-camion-back-end/docs/API.md), que es la fuente de verdad.

## 1. Cliente HTTP (`lib/core/api/api_client.dart`)

| Aspecto | Comportamiento actual |
|---|---|
| URL | `AppConfig.apiBaseUrl` (`--dart-define=API_BASE_URL`) + `/api/v1` + ruta |
| Cabeceras | `Accept: application/json`; `Authorization: Bearer <token>` si hay sesión; `Content-Type: application/json` si hay cuerpo |
| 2xx | Devuelve el JSON decodificado (`null` si el cuerpo está vacío) |
| 401 | Cierra la sesión local (`authProvider.logout`) y lanza `ApiException('La sesión expiró.')` |
| Otros errores | `ApiException` con los mensajes de `errors` (422) o `message`, y su `statusCode` |
| Sin red | `ApiException('Sin conexión con el servidor.')` (solo `ClientException`) |
| Timeout | **No hay timeout explícito**; agregarlo en FE-12 (p. ej. 15 s) |
| Descargas | `download()` devuelve bytes, tipo y nombre (`Content-Disposition`) |
| Pendiente | `X-Device-Id` (UUID de instalación) en las llamadas del chofer, para la administración de GPS (FE-03) |

## 2. Endpoints por funcionalidad

Leyenda del estado en el back-end: ✅ implementado · ⏳ pendiente (tarea BE).

| Funcionalidad | Repositorio | Método y ruta | Back-end | Comportamiento hoy | Tarea FE |
|---|---|---|---|---|---|
| Login | `auth_repository.dart` | `POST /auth/login` | ✅ | Real | — |
| Logout | `auth_repository.dart` | `POST /auth/logout` | ✅ | Real (ignora fallos de red) | — |
| Opciones del login | `auth_repository.dart` | `GET /auth/opciones` | ✅ | Real (si falla, no se ofrece nada opcional) | — |
| Código de dos pasos | `auth_repository.dart` | `POST /auth/dos-pasos/desafio` | ✅ | Real | — |
| Recuperación por correo | `auth_repository.dart` | `POST /auth/recuperacion/solicitar` · `restablecer` | ✅ | Real (enlace `#/restablecer?token=…&email=…`) | — |
| Contraseña y 2FA propios | `cuenta_repository.dart` | `POST /auth/password` · `/auth/dos-pasos/iniciar\|confirmar` · `DELETE /auth/dos-pasos` | ✅ | Real | — |
| Restablecer contraseña de chofer | `choferes_repository.dart` | `POST /choferes/{id}/restablecer-password` | ✅ | Real (clave mostrada una vez) | — |
| Administradores (solo modo real) | `administradores_repository.dart` | `/administradores…` | ✅ | Real | — |
| Perfil | — | `GET /auth/me` | ✅ (`ruta_activa` null, BE-11) | No se usa todavía | FE-03 |
| Camiones | `camiones_repository.dart` | `GET/POST/PUT/DELETE /camiones` | ✅ | Real; el `motivo` del DELETE se ignora (BE-02) | FE-09 (PBV) |
| Choferes | `choferes_repository.dart` | `GET/POST/PUT/DELETE /choferes` | ✅ | Real | FE-09 |
| Navegación del chofer | `osrm_repository.dart` | `GET {OSRM_BASE_URL}/route/v1/driving/…?steps=true&overview=full&geometries=geojson&annotations=true&alternatives=2` | Servidor OSRM (no es la API) | Real; recalcula como mínimo cada 15 s | — |
| Desvíos del chofer | `desvios_repository.dart` | `GET /chofer/desvios`, `PUT /chofer/desvios/{id}/motivo` | ✅ | Real; el motivo es opcional | — |
| Desvíos y calles problemáticas (admin) | `desvios_repository.dart` | `GET /rutas/{id}/desvios`, `GET /desvios/calles-problematicas` | ✅ | Real | — |
| Traza real de una ruta | `flota_repository.dart` | `GET /rutas/{id}/traza` | ✅ | Real; en rutas en curso se consulta cada ~12 s | — |
| Licencias | — | `/choferes/{id}/licencia[/verificar]` | ⏳ BE-12 | Sin pantalla | FE-09 |
| Puntos y sectores | `puntos_repository.dart`, `sectores_repository.dart` | `/puntos`, `GET /sectores?activo=1` | ✅ BE-03 | Real. El formulario elige el sector real (`sector_id`; sin elegir, la API asigna el más cercano y lo deja por revisar) y el nivel es opcional (vacío = sin medición; al editar solo se envía si cambió) | FE-05 (mostrar «sin medición», bandeja «Por revisar», gestión de sectores), FE-02 |
| Acciones masivas de puntos | `puntos_repository.dart`, `barra_seleccion.dart` | `POST /puntos/masivo` | ✅ | Modo «Seleccionar» del mapa y casillas de la lista; confirma con una simulación (`simular`) antes de aplicar | — |
| Sensores IoT | Sección «Sensores» del panel | `/dispositivos`, `/dispositivos/aprobar`, `/dispositivos/{id}/(desvincular\|mover\|desactivar\|reactivar\|rotar-token\|calibrar-vacio)`, `PATCH /dispositivos/{id}`; solo demo: `/dispositivos/simulador/completar` | ✅ BE-05, BE-06 | Lista con estado, sensores nuevos por vincular (código de la etiqueta), detalle con lectura en vivo (cada 5 s), calibración e historial. El token nunca se muestra | FE-06 |
| Privacidad (Ley 21.719) | Pantalla de aviso antes de operar (`AvisoPrivacidadScreen`), «Mis datos» del chofer (perfil y cuenta desactivada), «Anonimizar datos» en el menú de un chofer inactivo | `GET /auth/aviso-privacidad`, `POST /auth/aviso-privacidad/acuse`, `GET /chofer/mis-datos`, `POST /choferes/{id}/anonimizar` | ✅ | `aviso_privacidad.pendiente` de `/auth/me` o del login decide si se muestra el aviso; la descarga se guarda como JSON con `guardarArchivoProvider`; la anonimización pide motivo y la palabra ANONIMIZAR y oculta Editar y Reactivar | — |
| Flota en vivo | `fleet_map_polling_notifier.dart` | `GET /gps/flota` | ⏳ BE-07 | **Simulado** (no llama a la API) | FE-02 |
| GPS del chofer | `location_broadcaster_notifier.dart` | `POST /gps/ping` | ⏳ BE-07 | **Simulado** (no usa geolocator ni la API) | FE-03 |
| Administración de GPS | — | `GET /gps/dispositivos` | ⏳ BE-08 | Sin pantalla | FE-07 |
| Comunicaciones | — | `GET /comunicaciones/consumo` | ⏳ BE-09 | Sin pantalla | FE-08 |
| Rutas (admin) | `rutas_repository.dart` | `GET /rutas?fecha_programada&estado` | ⏳ BE-10 | Con 404 **usa `RutasEjemplo`** | FE-04, FE-11 |
| Generar ruta | `rutas_repository.dart` | `POST /rutas/generar` | ⏳ BE-10 | Con 404 **genera una ruta de ejemplo** | FE-04, FE-11 |
| Traza GPS | — | `GET /rutas/{id}/traza-gps` | ⏳ BE-07 | Sin uso | FE-11 |
| Ruta del chofer | `ruta_chofer_repository.dart` | `GET /chofer/ruta-activa` | ⏳ BE-11 | Real; con 404 muestra "sin ruta" | — |
| Iniciar / finalizar | `ruta_chofer_repository.dart` | `POST /rutas/{id}/iniciar\|finalizar` | ⏳ BE-11 | Real | — |
| Sincronizar outbox | `ruta_chofer_repository.dart` | `POST /rutas/{id}/sincronizar-lote` | ⏳ BE-11 | Real; falta `nivel_observado` | FE-03 |
| Cancelar ruta | `rutas_repository.dart` | `POST /rutas/{id}/cancelar` `{motivo}` | ✅ | Solo administrador; `409` si ya está completada o cancelada. El chofer ve el aviso por `cancelada` en `GET /chofer/ruta-activa` | — |
| Tablero KPI | `kpis_repository.dart` | `GET /kpis/dashboard` | ⏳ BE-13 | Con 404 **usa `kpiDashboardEjemplo`**; formato anterior (métricas) | FE-04, FE-10 |
| Metas KPI | — | `GET/PUT /kpis/metas` | ⏳ BE-13 | Sin pantalla | FE-10 |
| Alertas | `alertas_repository.dart` | `GET /kpis/alertas` | ⏳ BE-14 | Revisar si también cae a datos de ejemplo | FE-04, FE-10 |
| Exportar | `kpis_repository.dart` | `GET /kpis/exportar?formato=pdf\|csv` | ⏳ BE-14 | Real (falla con 404) | FE-10 |
| Reportes | `reportes_repository.dart` | `GET /reportes`, `GET /reportes/{tabla}?…&pagina=1&por_pagina=20`, `GET /exportaciones?tabla=…&formato=xlsx\|csv`, `GET /importaciones/{tipo}/plantilla` | ✅ BE-20 | Real. Vista previa de 20 filas con filtros y orden; «Descargar» baja la tabla completa con los mismos filtros; «Importar» usa el diálogo de importación y ofrece las plantillas | — |

## 3. Reglas para consumir la API

- Antes de implementar una pantalla nueva, verifica que el endpoint exista (`routes/api.php` del back-end) y que su `Resource` devuelva los campos que vas a parsear.
- Un 404 de un endpoint **no** se trata como "no implementado → usar datos de ejemplo". Se muestra un error con reintento ([ADR-0006](ADR/0006-sin-datos-simulados-en-la-app.md)).
- Las fechas llegan en UTC (ISO 8601) y se muestran en hora local de Chile.
- Los mensajes de error de la API ya vienen en español y se muestran tal cual.


## Inicio de la ruta

- «Iniciar ruta» envía `{latitud, longitud}` del chofer a `POST /rutas/{id}/iniciar` (el punto de prueba en demostración o una lectura del GPS, con hasta 8 s de espera). El servidor decide ahí el orden de visita: la parada más cercana primero y luego por cercanía. La app reemplaza la ruta guardada por la que devuelve la respuesta (orden, tramos, horas estimadas y trazado). Sin permiso o sin lectura se inicia sin posición y el servidor ordena desde la última posición conocida o el origen guardado.

## Origen, destino y rutas pendientes de ubicación

- `POST /rutas/generar` y `/rutas/multiples*` envían `origen` y `destino` solo si se eligieron en el mapa (`{tipo: "manual", latitud, longitud}`); por defecto, GPS del chofer y planta. `GET /rutas/multiples/disponibles` trae `origenes_gps` para repartir según dónde está cada chofer.
- Cantidad de puntos: `/rutas/generar` envía `cantidad`; `POST /rutas/multiples` envía `cantidad` y `punto_ids` por chofer. El servidor exige que sean los más llenos (Lleno antes que Alto, porcentaje, lectura más antigua con `lectura_en`); ante un `409` el panel actualiza los disponibles y conserva las cantidades.
- Criterio y selección a mano: se envían `criterio` (`llenos` o `cercanos`), `cantidad` y `punto_ids` (lo que muestra la vista previa); el panel aplica las mismas reglas que el servidor (`reparto_rutas.dart`: cambiar ambos juntos). La cercanía se mide desde el origen del mapa, `origenes_gps` o `ultimas_posiciones`. Lo elegido a mano va con `manual: true`; en varias rutas, tras cualquier cambio a mano van así todas. `no_disponibles` trae el motivo de lo que no se puede agregar. La vista previa de una ruta usa `/rutas/multiples/previsualizar`.
- Estado `pendiente_ubicacion`: el panel ofrece «Elegir origen manualmente» (`POST /rutas/{id}/origen`) y cancelar. La app del chofer muestra «Activa tu GPS para generar tu ruta» y envía su posición por `POST /gps/ping` (en cola si no hay señal) hasta que la ruta pasa a `planificada`.
- `GET /rutas/avisos` alimenta la campana del administrador.

## Cola offline del chofer

- Cada recolección guarda el `user_id` de quien la marcó y solo se envía con su token; la cola de otra cuenta queda retenida hasta que esa cuenta vuelva a iniciar sesión. Al cerrar sesión con pendientes se avisa.
- Reintentos solo ante red, tiempo agotado, 408, 429 y 5xx, con espera creciente (30 s, ×2, tope 10 min; los 5xx se rinden tras 8 intentos). `401` conserva todo y vuelve al login. `403`, `404`, `409` y `422` pasan a "fallidas": se muestran con su motivo y el chofer decide reintentarlas o descartarlas.
- «Hoy» y los filtros de fecha usan la hora de Santiago (`lib/core/format/zona_horaria.dart`), no la del dispositivo.
