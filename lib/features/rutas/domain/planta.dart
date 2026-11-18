import 'dart:math' as math;

import 'ruta_activa.dart';

/// Planta de Terranova Trunkay (Padre Las Casas): origen y destino de las
/// rutas generadas.
const GeoPunto plantaTerranova = GeoPunto(-38.7655, -72.5865);

const String plantaTerranovaNombre = 'Planta Terranova · Padre Las Casas';

/// Distancia en línea recta entre dos coordenadas, en kilómetros.
double distanciaKm(GeoPunto a, GeoPunto b) {
  const radioTierra = 6371.0;
  double rad(double g) => g * math.pi / 180;
  final dLat = rad(b.latitud - a.latitud);
  final dLng = rad(b.longitud - a.longitud);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.latitud)) *
          math.cos(rad(b.latitud)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * radioTierra * math.asin(math.sqrt(h));
}

/// `AAAA-MM-DD` de una fecha local.
String fechaApi(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-'
    '${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';
