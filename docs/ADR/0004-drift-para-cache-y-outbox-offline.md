# ADR-0004: Drift para la caché de la ruta y el outbox offline

- **Estado:** Aceptada
- **Fecha:** 2026-10-28
- **Relacionado con:** ADR-0008 del back-end (idempotencia por `sync_uuid`)

## Contexto
El chofer trabaja con señal intermitente. Debe ver su ruta y registrar recolecciones sin red, sin perder ni duplicar registros.

## Decisión
- Drift (SQLite) con las tablas `CachedRoutes` (JSON de la ruta del día) y `PendingCollectionsOutbox` (recolecciones con `sync_uuid`, hora local, intentos y último error).
- En web, Drift usa `sqlite3.wasm` con un worker compilado (`tool/drift_worker.dart`).
- `SyncOutboxService` envía los pendientes en lote y los borra solo tras un 2xx.
- FE-03 agrega una cola de pings GPS con el mismo patrón.

## Alternativas consideradas
- **SharedPreferences o Hive:** sin transacciones ni consultas, poco adecuados para una cola confiable.
- **sqflite directo:** sin tipado ni migraciones generadas.

## Consecuencias
- Cada cambio de esquema requiere subir `schemaVersion` y escribir la migración (con prueba).
- Hay que regenerar el código (`build_runner`) tras modificar las tablas.
