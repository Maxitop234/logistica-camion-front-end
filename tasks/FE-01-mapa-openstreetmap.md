# FE-01 · Mapa real con OpenStreetMap (`flutter_map`)

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Maximiliano |
| Depende de | — |
| Origen | Reemplazar el mapa esquemático por un mapa real, gratuito y sin cuota; ADR-0005 |

## Objetivo
Un widget de mapa reutilizable con teselas reales de OpenStreetMap que reemplaza al mapa esquemático en todas las vistas.

## Alcance
- Incluye: dependencias `flutter_map` y `latlong2`; widget `EcoMapa` con capas configurables (puntos por estado de llenado, camiones con rumbo, polilínea de ruta, planta), leyenda, atribución, centrado y ajuste a los límites; decodificador de *encoded polyline* (precisión 5); `OSM_TILE_URL` y `OSM_USER_AGENT_PACKAGE` en `AppConfig`.
- No incluye: conectar datos reales (FE-02, FE-05, FE-11), salvo reemplazar el widget donde hoy se usa `EcoSchematicMap`.

## Pasos sugeridos
1. Agregar `flutter_map` y `latlong2` (versiones estables actuales) y quitar `google_maps_flutter` si nada lo usa.
2. `lib/core/widgets/eco_mapa.dart`: `FlutterMap` con `TileLayer(urlTemplate: AppConfig.osmTileUrl, userAgentPackageName: AppConfig.osmUserAgentPackage)`, `MarkerLayer`, `PolylineLayer` y `RichAttributionWidget` ("© OpenStreetMap contributors").
3. Marcadores accesibles: color por estado (reutilizar `coloresLlenado`) **más** ícono o texto (no depender solo del color), tooltip con nombre y porcentaje, tamaño táctil ≥ 48 px.
4. Utilidad `decodificarPolyline(String) → List<LatLng>` con pruebas (si `polyline.dart` ya decodifica, reutilizarla).
5. Centro por defecto en Temuco (`-38.7359, -72.5904`) y `fitCamera` a los puntos visibles.
6. Reemplazar `EcoSchematicMap` en Flota, Rutas y Mi ruta; eliminarlo al final junto con sus pruebas.
7. En las pruebas, un `TileProvider` falso para no descargar teselas.
8. Actualizar `docs/diseno.md` (sección del mapa) y `docs/ARCHITECTURE.md` §6.

## Criterios de aceptación
- [ ] En web y Android se ven las calles reales de Temuco y Padre Las Casas, con zoom y desplazamiento.
- [ ] La atribución de OSM está siempre visible.
- [ ] El tema oscuro no rompe la legibilidad de marcadores y leyenda.
- [ ] `flutter analyze` sin problemas; las pruebas no hacen peticiones de red.
- [ ] No quedan referencias a `EcoSchematicMap` ni a `google_maps_flutter`.

## Archivos probables
`pubspec.yaml`, `lib/core/config/app_config.dart`, `lib/core/widgets/eco_mapa.dart`, `lib/features/rutas/domain/polyline.dart`, vistas de flota, rutas y chofer, `test/core/eco_mapa_test.dart`, `test/support/`.
