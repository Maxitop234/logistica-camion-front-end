# FE-08 · Sección Comunicaciones (ancho de banda)

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-09 |
| Origen | Visibilidad del ancho de banda y del costo mensual de transferencia de datos; ADR-0007 del back-end |

## Objetivo
Una vista que muestra, con datos medidos, el consumo de datos y la calidad de enlace de cada sensor y cada teléfono, con la estimación mensual.

## Pasos sugeridos
1. Funcionalidad `lib/features/comunicaciones/` y sección en el menú (o pestaña dentro de "GPS" y "Sensores" si el menú queda largo; decidir con `docs/diseno.md`).
2. Filtros de periodo y tipo (sensores IoT o teléfonos).
3. Por origen: peticiones, MB enviados y recibidos, bytes promedio por petición, errores, RSSI promedio (sensores) y **estimación mensual en MB**.
4. Totales arriba (tarjetas) y un gráfico de consumo diario.
5. Mostrar la `nota_medicion` de la API (bytes de cuerpo HTTP, sin cabeceras TLS) para no sobreafirmar en la demo.

## Criterios de aceptación
- [ ] Muestra los valores reales del sensor y del teléfono del piloto.
- [ ] La estimación mensual coincide con la API y con DOC-01.
- [ ] Funciona en celular y escritorio.

## Archivos probables
`lib/features/comunicaciones/**`, `test/features/comunicaciones/*`.
