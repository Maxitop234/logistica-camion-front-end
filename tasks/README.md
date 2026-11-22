# Tareas del cliente Flutter

El **índice general** (back-end, IoT, documentación y este repo, con el camino crítico hasta la demo final) está en [`../../logistica-camion-back-end/tasks/README.md`](../../logistica-camion-back-end/tasks/README.md). Al cambiar el estado de una tarea FE, actualízalo **aquí, en la ficha y en el índice general**.

Estados: `Pendiente` · `En progreso` · `Bloqueada` · `Hecha`. Prioridad: **P0** demo final · **P1** calidad · **P2** posterior.
La plantilla de ficha está en el índice general.

| ID | Tarea | Prio | Depende de | Resp. | Sprint | Estado |
|---|---|---|---|---|---|---|
| [FE-12](FE-12-configuracion-por-entorno.md) | Configuración por entorno, red y builds de demo | P0 | BE-16 | Maximiliano | A | Pendiente |
| [FE-01](FE-01-mapa-openstreetmap.md) | Mapa real con OpenStreetMap (`flutter_map`) | P0 | — | Maximiliano | A | Pendiente |
| [FE-05](FE-05-puntos-y-sectores.md) | Mantenedor de puntos de reciclaje y sectores | P0 | BE-03, FE-01 | Nelson | A | En progreso |
| [FE-09](FE-09-licencias-de-choferes.md) | Licencias en la sección Choferes | P0 | BE-12 | Nelson | A | Pendiente |
| [FE-11](FE-11-generador-de-rutas-real.md) | Generador de rutas sobre puntos reales con mapa | P0 | BE-10, FE-01 | Maximiliano | B | Pendiente |
| [FE-04](FE-04-eliminar-datos-de-ejemplo.md) | Eliminar los datos de ejemplo (rutas y KPI) | P0 | BE-10, BE-13 | Nelson | B–C | Pendiente |
| [FE-03](FE-03-gps-real-del-telefono.md) | Transmisión GPS real desde el teléfono del chofer | P0 | BE-07, BE-11 | Maximiliano | B | Pendiente |
| [FE-02](FE-02-flota-en-vivo-real.md) | Flota en vivo con datos reales | P0 | BE-07, BE-03, FE-01 | Maximiliano | B | Pendiente |
| [FE-06](FE-06-kits-de-sensores.md) | Mantenedor de kits de sensores | P0 | BE-05, BE-06 | Nelson | B | Pendiente |
| [FE-07](FE-07-administracion-de-gps.md) | Sección Administración de GPS | P0 | BE-08 | Nelson | B | Pendiente |
| [FE-08](FE-08-comunicaciones.md) | Sección Comunicaciones (ancho de banda) | P0 | BE-09 | Nelson | B | Pendiente |
| [FE-10](FE-10-tablero-kpi-con-metas.md) | Tablero de KPI con metas | P0 | BE-13, BE-14 | Nelson | C | Pendiente |
| [FE-13](FE-13-pruebas-sin-datos-simulados.md) | Pruebas de integración y regresión sin datos simulados | P1 | FE-02, FE-04 | Nelson | C | Pendiente |

## Trabajar antes de que exista el endpoint

Se puede avanzar en la UI, el dominio y el parseo con `MockClient` y el contrato de `../logistica-camion-back-end/docs/API.md`. **No** se fusiona código que muestre datos de ejemplo cuando el endpoint falla ([ADR-0006](../docs/ADR/0006-sin-datos-simulados-en-la-app.md)). La tarea queda `Bloqueada` por la BE hasta poder probar contra la API real.
