# FE-13 · Pruebas de integración y regresión sin datos simulados

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P1 |
| Responsable sugerido | Nelson |
| Depende de | FE-02, FE-04 (y en general las FE P0) |
| Origen | Plan de pruebas (E2E, regresión, compatibilidad, conectividad intermitente); ADR-0006 |

## Objetivo
Un conjunto de pruebas que verifica los flujos principales sin simuladores y que se puede ejecutar antes de cada entrega.

## Pasos sugeridos
1. Fixtures JSON en `test/support/fixtures/` copiados de respuestas reales de staging (anonimizadas), un archivo por endpoint.
2. Pruebas de widgets con `MockClient` para: login por rol, mapa de flota, puntos, sensores, GPS, comunicaciones, licencias, generar ruta, tablero de KPI.
3. `integration_test/` con el flujo del chofer: login → ruta → iniciar → recolectar sin red → reconectar → sincronizar → finalizar, contra staging o una API local.
4. Mantener el harness visual (360 px y escritorio) para todas las vistas nuevas.
5. Una prueba que falle si reaparecen `Ejemplo`, `Simulad` o `esEjemplo` en `lib/` (búsqueda en el árbol de fuentes).
6. Agregar `flutter analyze` y `flutter test` a un workflow de GitHub Actions si aún no existe.

## Criterios de aceptación
- [ ] `flutter test` pasa sin red.
- [ ] El flujo offline del chofer pasa al menos 20 ciclos de corte y reconexión sin pérdidas ni duplicados, registrado en esta ficha.
- [ ] CI ejecuta el análisis y las pruebas en cada PR.

## Archivos probables
`test/**`, `integration_test/**`, `.github/workflows/flutter.yml`.
