# FE-02 · Flota en vivo con datos reales

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Maximiliano |
| Depende de | BE-07 (`/gps/flota`), BE-03 (`/puntos`), FE-01 |
| Origen | La flota del mapa hoy es simulada; ADR-0006 |

## Objetivo
La sección Mapa del administrador muestra la posición real de los camiones (GPS de los teléfonos) y el estado real de los puntos, actualizados cada 10–15 s.

## Alcance
- Incluye: reescribir `FleetMapPollingNotifier` para consultar `GET /gps/flota` y `GET /puntos?activo=1`, parsear `FlotaEnVivo` desde JSON, indicar la antigüedad de cada posición y sacar del mapa (o atenuar) los camiones sin señal.
- No incluye: la administración de los teléfonos (FE-07).

## Pasos sugeridos
1. `FlotaRepository` con `flota()` y `puntos()`; `CamionEnMapa.fromJson` y `ContenedorIot`/`PuntoEnMapa.fromJson` según `docs/API.md` §4.2 y §4.5 del back-end.
2. `FleetMapPollingNotifier` como `AsyncNotifier` `autoDispose` con un `Timer.periodic(intervalo)` (`FLOTA_POLLING_SEGUNDOS`): primera carga inmediata, botón "Actualizar", cancelación en `onDispose`. Ante un error transitorio, mantener el último dato y mostrar un aviso.
3. Mostrar "actualizado hace N s" por camión (`segundos_desde_ultimo_ping`) y un estado visual si supera 60 s.
4. Eliminar `_CamionSimulado`, `_ContenedorSimulado` y toda la interpolación.
5. Actualizar `flota_en_vivo_test.dart` con `MockClient`.

## Criterios de aceptación
- [ ] Con un teléfono transmitiendo en staging, el camión se mueve en el mapa del panel en ≤ 30 s.
- [ ] Sin camiones en ruta, el mapa muestra los puntos y un mensaje "Ningún camión en ruta" (no camiones inventados).
- [ ] Al salir de la sección, no quedan peticiones periódicas (prueba de `dispose`).
- [ ] `grep -n "Simulad" lib/features/flota` no devuelve nada.

## Archivos probables
`lib/features/flota/{data,domain,application,presentation}/*`, `test/features/flota/flota_en_vivo_test.dart`.
