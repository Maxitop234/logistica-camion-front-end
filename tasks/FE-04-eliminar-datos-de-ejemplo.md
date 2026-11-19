# FE-04 · Eliminar los datos de ejemplo (rutas y KPI)

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-10 (rutas) y BE-13/BE-14 (KPI); la parte de rutas puede cerrarse antes que la de KPI |
| Origen | ADR-0006 (sin datos simulados) |

## Objetivo
Ninguna pantalla muestra datos inventados: si la API falla, se ve un error con reintento.

## Contexto
`rutas_repository.dart` y `kpis_repository.dart` capturan el 404 (`endpointNoImplementado`) y devuelven `RutasEjemplo` y `kpiDashboardEjemplo`, marcados solo internamente con `ConOrigen.esEjemplo`. El usuario no lo nota.

## Pasos sugeridos
1. Eliminar `lib/features/rutas/data/rutas_ejemplo.dart`, `lib/features/kpis/data/kpis_ejemplo.dart`, `ConOrigen`, `endpointNoImplementado` y los providers asociados.
2. Los repositorios devuelven los modelos directamente y propagan `ApiException`; las vistas usan `AsyncValue` con `ErrorRetry`.
3. Revisar `alertas_repository.dart` por la misma lógica.
4. Reescribir las pruebas de `rutas_section_test.dart` y `kpis_section_test.dart` con `MockClient` y fixtures en `test/support/`.
5. Actualizar `docs/API.md` (columna "Comportamiento hoy") y `docs/ARCHITECTURE.md` §6.

## Criterios de aceptación
- [ ] `grep -rn "Ejemplo\|esEjemplo\|endpointNoImplementado" lib/` no devuelve nada.
- [ ] Con la API respondiendo 404 o 500, Rutas y KPI muestran un error con reintento.
- [ ] Con la API real (BE-10 y BE-13), las vistas muestran los datos reales.
- [ ] `flutter test` pasa completo.

## Archivos probables
`lib/features/rutas/data/*`, `lib/features/kpis/data/*`, `lib/features/rutas/application/rutas_notifier.dart`, `lib/features/kpis/application/*`, `test/features/{rutas,kpis}/*`, `test/support/*`.
