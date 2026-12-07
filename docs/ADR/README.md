# Decisiones de arquitectura (ADR) — cliente Flutter

Mismo formato y reglas que en el back-end ([`../../../logistica-camion-back-end/docs/ADR/README.md`](../../../logistica-camion-back-end/docs/ADR/README.md)): un archivo por decisión, inmutable una vez aceptado.

## Índice

| ADR | Título | Estado | Fecha |
|---|---|---|---|
| [0001](0001-registrar-decisiones-con-adr.md) | Registrar las decisiones de arquitectura con ADR | Aceptada | 2026-11-18 |
| [0002](0002-flutter-base-unica-web-y-movil.md) | Flutter como base única para el panel web y la app del chofer | Aceptada | 2026-10-24 |
| [0003](0003-riverpod-para-estado.md) | Riverpod (Notifier/AsyncNotifier) para el estado | Aceptada | 2026-10-28 |
| [0004](0004-drift-para-cache-y-outbox-offline.md) | Drift para la caché de la ruta y el outbox offline | Aceptada | 2026-10-28 |
| [0005](0005-flutter-map-con-openstreetmap.md) | `flutter_map` con OpenStreetMap en lugar de `google_maps_flutter` | **Propuesta** | 2026-11-18 |
| [0006](0006-sin-datos-simulados-en-la-app.md) | Sin datos simulados ni de ejemplo en la app | Aceptada | 2026-11-18 |
| [0007](0007-arquitectura-por-funcionalidades.md) | Organización por funcionalidades y capas | Aceptada | 2026-10-28 |
| [0008](0008-configuracion-por-entorno-con-dart-define.md) | Configuración por entorno con `--dart-define` | Aceptada | 2026-10-28 |
| [0009](0009-token-de-sesion-en-almacenamiento-seguro.md) | Token de sesión en almacenamiento seguro | Aceptada | 2026-12-07 |

## Decisiones del back-end que afectan al cliente

- [ADR-0004 · GPS desde el teléfono del chofer](../../../logistica-camion-back-end/docs/ADR/0004-gps-desde-el-telefono-del-chofer.md)
- [ADR-0005 · OpenStreetMap y OSRM](../../../logistica-camion-back-end/docs/ADR/0005-openstreetmap-y-osrm-en-lugar-de-google-maps.md)
- [ADR-0008 · Sincronización offline idempotente](../../../logistica-camion-back-end/docs/ADR/0008-sincronizacion-offline-idempotente.md)
- [ADR-0009 · KPI como resultado contra meta](../../../logistica-camion-back-end/docs/ADR/0009-kpi-como-resultado-contra-meta.md)
- [ADR-0010 · Validación documental de licencias](../../../logistica-camion-back-end/docs/ADR/0010-validacion-documental-de-licencias.md)
- [ADR-0011 · Tiempo real por polling HTTP](../../../logistica-camion-back-end/docs/ADR/0011-tiempo-real-por-polling-http.md)
- [ADR-0013 · Estado de los puntos sin sensor](../../../logistica-camion-back-end/docs/ADR/0013-estado-de-puntos-sin-sensor.md)
