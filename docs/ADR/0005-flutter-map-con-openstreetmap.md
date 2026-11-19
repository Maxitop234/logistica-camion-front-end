# ADR-0005: `flutter_map` con OpenStreetMap en lugar de `google_maps_flutter`

- **Estado:** Propuesta
- **Fecha:** 2026-11-18
- **Relacionado con:** ADR-0005 del back-end (OSM + OSRM); FE-01, FE-02, FE-05, FE-11

## Contexto
`google_maps_flutter` está en `pubspec.yaml`, pero nunca se configuró la API key: el mapa del panel es un dibujo esquemático (`EcoSchematicMap`). No muestra calles ni ubicaciones reales. OpenStreetMap es gratuito y tiene una API abierta.

## Decisión
- Usar `flutter_map` con `latlong2` y teselas de OpenStreetMap (`OSM_TILE_URL`), en web, Android e iOS.
- Mostrar siempre la atribución "© OpenStreetMap contributors" y enviar un User-Agent identificable (`OSM_USER_AGENT_PACKAGE`), según la política de uso de teselas.
- Un widget común `EcoMapa` en `lib/core/widgets/` con capas de puntos (color por estado de llenado), camiones, la polilínea de la ruta (decodificada de `encoded_polyline`) y la planta.
- Quitar `google_maps_flutter` de `pubspec.yaml` y eliminar `EcoSchematicMap` cuando ya no se use.

## Alternativas consideradas
- **`google_maps_flutter`:** requiere API key y facturación, que nunca se configuraron.
- **Mapbox:** requiere token y tiene cuota.

## Consecuencias
- El mapa muestra calles reales de Temuco sin costo.
- Para uso intensivo en producción, evaluar un proveedor de teselas o un servidor propio.
- Las pruebas de widgets no deben descargar teselas: usar un `TileProvider` falso en `test/support/`.
