import '../../rutas/domain/ruta_activa.dart';

/// Máximo de paradas intermedias que acepta el enlace de Google Maps.
const int maxWaypointsGoogleMaps = 9;

String _c(GeoPunto p) =>
    '${p.latitud.toStringAsFixed(6)},${p.longitud.toStringAsFixed(6)}';

/// Enlace de Google Maps con TODAS las paradas pendientes: la última como
/// destino y las anteriores como paradas intermedias (hasta
/// [maxWaypointsGoogleMaps]; si hay más, se conservan las más próximas). El
/// [fin] de la ruta cierra el recorrido cuando cabe.
Uri googleMapsUriParadas(
  List<GeoPunto> pendientes, {
  GeoPunto? origen,
  GeoPunto? fin,
}) {
  if (pendientes.isEmpty) {
    throw ArgumentError('No hay paradas pendientes');
  }
  final todas = <GeoPunto>[
    ...pendientes,
    if (fin != null && pendientes.length <= maxWaypointsGoogleMaps) fin,
  ];
  final limitadas = todas.length > maxWaypointsGoogleMaps + 1
      ? todas.sublist(0, maxWaypointsGoogleMaps + 1)
      : todas;
  final destino = limitadas.last;
  final intermedias = limitadas.sublist(0, limitadas.length - 1);
  return Uri.https('www.google.com', '/maps/dir/', <String, String>{
    'api': '1',
    if (origen != null) 'origin': _c(origen),
    'destination': _c(destino),
    if (intermedias.isNotEmpty) 'waypoints': intermedias.map(_c).join('|'),
    'travelmode': 'driving',
  });
}
