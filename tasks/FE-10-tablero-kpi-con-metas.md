# FE-10 · Tablero de KPI con metas

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-13, BE-14 |
| Origen | Los indicadores iniciales eran métricas, no KPI; ADR-0009 del back-end |

## Objetivo
El tablero presenta cada KPI como **resultado contra meta**, con numerador y denominador, separa visualmente las métricas base y permite editar las metas.

## Contexto
`kpi_dashboard.dart` parsea hoy el formato anterior (un bloque por KPI con promedios). El contrato nuevo está en `docs/API.md` §4.8 del back-end.

## Pasos sugeridos
1. Reescribir `KpiDashboard`: `kpis: List<Kpi>` (`id`, `nombre`, `formula`, `numerador`, `denominador`, `valor`, `unidad`, `meta`, `comparador`, `cumple`, `serie`) + `Metricas`.
2. Tarjeta de KPI: valor grande, meta, estado (cumple o no cumple, con texto e ícono además del color), "17 de 20 rutas", fórmula en un tooltip y serie con la línea de la meta.
3. "Sin datos" cuando `valor` es `null` (nunca 0 %).
4. Sección "Métricas operativas" separada (promedios, conteos, ranking), con el rótulo **Métricas**, no KPI.
5. Diálogo "Metas" (`GET/PUT /kpis/metas`) solo para administradores.
6. Mantener los filtros de periodo, chofer y camión, y la exportación PDF/CSV.
7. Alertas desde la API real (sin ejemplo).

## Criterios de aceptación
- [ ] Cada KPI muestra valor, meta y estado; ninguna tarjeta presenta un promedio como KPI.
- [ ] Cambiar una meta actualiza el estado al recargar.
- [ ] Con datos reales del piloto, los valores coinciden con la API y con el reporte exportado.
- [ ] Funciona en celular y escritorio; sin datos, lo dice claramente.

## Archivos probables
`lib/features/kpis/**`, `test/features/kpis/*`.
