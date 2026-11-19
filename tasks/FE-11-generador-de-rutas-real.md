# FE-11 · Generador de rutas sobre puntos reales con mapa

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Maximiliano |
| Depende de | BE-10, FE-01 (y BE-07 para la traza real) |
| Origen | ADR-0005 y ADR-0013 del back-end |

## Objetivo
El administrador elige la fecha (y el sector sugerido por el día), el camión y el chofer, genera la ruta con OSRM y la ve sobre el mapa real con el orden de las paradas, los puntos excluidos y las horas estimadas. Después compara la ruta planificada con la traza GPS real.

## Pasos sugeridos
1. Formulario: fecha → sectores de ese día (de `/sectores`; son varios por día, con más de 100 puntos) **repartidos entre los dos camiones** (selección múltiple; los ya asignados a otra ruta de esa fecha aparecen marcados) → camión → chofer. Solo se ofrecen choferes con licencia habilitada (BE-12); el resto aparece deshabilitado con el motivo.
2. Antes de confirmar: vista previa con cada punto y su motivo (sensor `alto`/`lleno`, observación, calendario por estado desconocido o excluido por nivel bajo), con la opción de incluir o excluir a mano (`incluir_punto_ids` / `excluir_punto_ids`).
3. Resultado: polilínea decodificada sobre `EcoMapa`, paradas numeradas, puntos excluidos atenuados, resumen (incluidos, excluidos, km, min) y `modo_calculo` visible ("Ruta optimizada (OSRM)" o "Modo degradado por proximidad").
3. Detalle de la ruta: estado, horas estimadas frente a reales por parada y la capa de la traza GPS (`/rutas/{id}/traza-gps`).
4. Cancelar una ruta planificada (con motivo).
5. La planta se toma de la ruta o de la configuración, no de una constante (revisar `planta.dart`).

## Criterios de aceptación
- [ ] Con los puntos reales, la ruta se dibuja siguiendo calles reales.
- [ ] Si la API devuelve `modo_calculo = "proximidad"`, se indica en pantalla.
- [ ] Una ruta ejecutada muestra la traza real junto a la planificada.
- [ ] Sin puntos listos, se ve el mensaje de la API (422), no una ruta inventada.

## Archivos probables
`lib/features/rutas/**`, `test/features/rutas/*`.
