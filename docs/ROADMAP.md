# Hoja de ruta del cliente

El plan completo (ambos repos, hitos y riesgos) está en [`../../logistica-camion-back-end/docs/ROADMAP.md`](../../logistica-camion-back-end/docs/ROADMAP.md). Este resumen ordena solo las tareas del cliente.

## Situación al 18-11-2026

- ✅ Login por rol, shell responsivo, tema, zoom, mantenedores de camiones y choferes, flujo del chofer con Drift.
- ⚠️ Mapa esquemático, flota y GPS simulados, rutas y KPI con datos de ejemplo: **no pueden llegar así a la demo final**.
- ⏳ Faltan secciones: puntos, kits de sensores, administración de GPS, comunicaciones y validación de licencias.

## Plan

| Sprint | Fechas | Tareas del cliente | Bloqueado por (back-end) |
|---|---|---|---|
| A · Datos reales | 19-11 → 25-11 | FE-12 Configuración por entorno · FE-01 Mapa OSM · FE-05 Puntos y sectores · FE-09 Licencias | BE-16, BE-03, BE-12 |
| B · Operación real | 26-11 → 02-12 | FE-11 Generador de rutas real · FE-03 GPS real · FE-02 Flota real · FE-04 (rutas) · FE-06 Sensores · FE-07 Administración de GPS · FE-08 Comunicaciones | BE-10, BE-11, BE-07, BE-05, BE-06, BE-08, BE-09 |
| C · KPI y demo final | 03-12 → 09-12 | FE-10 Tablero de KPI con metas · FE-04 (KPI) · FE-13 Pruebas sin datos simulados | BE-13, BE-14 |

**Mientras una BE no esté lista**, la tarea FE puede avanzar en la UI y el parseo con pruebas basadas en `MockClient` y el contrato de `docs/API.md` del back-end, pero **no se fusiona con fallbacks a datos de ejemplo**.

## Criterio de "listo para la demo final"

- [ ] `grep -rn "simulad\|Ejemplo\|esEjemplo" lib/` no devuelve lógica de datos falsos.
- [ ] El panel web en staging muestra puntos, camiones y rutas reales sobre OpenStreetMap.
- [ ] El APK release instalado en el teléfono del chofer transmite el GPS real y sincroniza recolecciones hechas en modo avión.
- [ ] Están las secciones Sensores, GPS, Comunicaciones y Licencias, con datos reales.
- [ ] El tablero muestra los KPI con su meta y la exportación funciona.
