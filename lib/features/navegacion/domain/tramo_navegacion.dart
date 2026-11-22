import '../../rutas/domain/ruta_activa.dart';
import 'geo.dart' as geo_;
import 'geo.dart' show acumulado, lineaSegura;

/// Maniobra de un tramo (un `step` de OSRM): ocurre en [ubicacion] y la vía
/// que sigue se llama [nombreCalle] durante [distanciaM] metros.
class PasoNavegacion {
  const PasoNavegacion({
    required this.tipo,
    required this.modificador,
    required this.nombreCalle,
    required this.distanciaM,
    required this.duracionS,
    required this.ubicacion,
    required this.inicioM,
    this.salidaRotonda,
  });

  final String tipo;
  final String? modificador;
  final String nombreCalle;
  final double distanciaM;
  final double duracionS;
  final GeoPunto ubicacion;

  /// Metros desde el inicio del tramo hasta esta maniobra.
  final double inicioM;
  final int? salidaRotonda;

  double get finM => inicioM + distanciaM;
}

/// Ruta por calle desde la posición del camión hasta una parada.
class TramoNavegacion {
  TramoNavegacion({
    required this.geometria,
    required this.distanciaM,
    required this.duracionS,
    required this.pasos,
    this.incluyePeaje = false,
    this.etiqueta = '',
    this.destinoCalle,
    this.accesoAPieM = 0,
    this.duracionNodos,
  }) : acum = acumulado(geometria);

  final List<GeoPunto> geometria;
  final List<double> acum;
  final double distanciaM;
  final double duracionS;
  final List<PasoNavegacion> pasos;
  final bool incluyePeaje;

  /// "Más rápida" / "Más corta" cuando hay alternativas.
  final String etiqueta;

  /// Punto de la calle más cercano al contenedor (donde OSRM termina la ruta).
  final GeoPunto? destinoCalle;

  /// Metros a pie entre [destinoCalle] y el contenedor (0 si está en la calle).
  final double accesoAPieM;

  /// Segundos acumulados en cada vértice (annotations), si calzan con la geometría.
  final List<double>? duracionNodos;

  double get largoGeometriaM => acum.isEmpty ? 0 : acum.last;

  /// Convierte metros de geometría a metros "OSRM" (los pasos suman [distanciaM]).
  double get _factor => largoGeometriaM == 0 ? 1 : distanciaM / largoGeometriaM;

  /// Metros que faltan para terminar el tramo desde [progresoGeomM].
  double restanteM(double progresoGeomM) =>
      (largoGeometriaM - progresoGeomM).clamp(0, double.infinity) * _factor;

  /// Segundos que faltan desde [progresoGeomM] (usa annotations si hay).
  double restanteS(double progresoGeomM) {
    final nodos = duracionNodos;
    if (nodos != null && nodos.length == geometria.length) {
      var i = 0;
      while (i < acum.length - 2 && acum[i + 1] < progresoGeomM) {
        i++;
      }
      final largo = acum[i + 1] - acum[i];
      final t = largo == 0
          ? 0.0
          : ((progresoGeomM - acum[i]) / largo).clamp(0.0, 1.0);
      final hecho = nodos[i] + (nodos[i + 1] - nodos[i]) * t;
      return (nodos.last - hecho).clamp(0, double.infinity);
    }
    return duracionS *
        (restanteM(progresoGeomM) / (distanciaM == 0 ? 1 : distanciaM));
  }

  /// Índice del paso en curso: el último cuya maniobra ya se pasó.
  int indicePaso(double progresoGeomM) {
    final p = progresoGeomM * _factor;
    var idx = 0;
    for (var i = 0; i < pasos.length; i++) {
      if (pasos[i].inicioM <= p + 1) {
        idx = i;
      }
    }
    return idx;
  }

  /// Metros que faltan hasta la próxima maniobra (la del paso siguiente).
  double metrosAProximaManiobra(double progresoGeomM) {
    final i = indicePaso(progresoGeomM);
    final fin = pasos[i].finM;
    return (fin - progresoGeomM * _factor).clamp(0, double.infinity);
  }

  bool get tieneAccesoAPie => accesoAPieM > 12 && destinoCalle != null;

  /// Interpreta una ruta de la respuesta de OSRM (`geometries=geojson`).
  /// [destino] es la coordenada pedida; [waypointDestino] el waypoint devuelto.
  static TramoNavegacion? desdeOsrm(
    Map<String, dynamic> ruta, {
    required GeoPunto destino,
    Map<String, dynamic>? waypointDestino,
    String etiqueta = '',
  }) {
    final geo = ruta['geometry'];
    if (geo is! Map<String, dynamic>) {
      return null;
    }
    final coords = geo['coordinates'];
    if (coords is! List || coords.length < 2) {
      return null;
    }
    final geometria = lineaSegura(<GeoPunto>[
      for (final Object? c in coords)
        if (c is List && c.length >= 2 && c[0] is num && c[1] is num)
          GeoPunto((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ]);
    if (geometria.length < 2) {
      return null;
    }
    final legs = ruta['legs'];
    final leg = legs is List && legs.isNotEmpty
        ? legs.first as Map<String, dynamic>
        : <String, dynamic>{};
    final pasos = <PasoNavegacion>[];
    var inicio = 0.0;
    var peaje = false;
    for (final Object? s in (leg['steps'] as List<dynamic>? ?? <dynamic>[])) {
      final paso = s! as Map<String, dynamic>;
      final man =
          paso['maneuver'] as Map<String, dynamic>? ?? <String, dynamic>{};
      final loc = man['location'] as List<dynamic>?;
      if (loc == null) {
        continue;
      }
      final dist = (paso['distance'] as num?)?.toDouble() ?? 0;
      pasos.add(
        PasoNavegacion(
          tipo: man['type'] as String? ?? 'turn',
          modificador: man['modifier'] as String?,
          nombreCalle: (paso['name'] as String?) ?? '',
          distanciaM: dist,
          duracionS: (paso['duration'] as num?)?.toDouble() ?? 0,
          ubicacion: GeoPunto(
            (loc[1] as num).toDouble(),
            (loc[0] as num).toDouble(),
          ),
          inicioM: inicio,
          salidaRotonda: (man['exit'] as num?)?.toInt(),
        ),
      );
      inicio += dist;
      for (final Object? inter
          in (paso['intersections'] as List<dynamic>? ?? <dynamic>[])) {
        final clases = (inter! as Map<String, dynamic>)['classes'];
        if (clases is List && clases.contains('toll')) {
          peaje = true;
        }
      }
    }
    List<double>? nodos;
    final anot = leg['annotation'];
    if (anot is Map<String, dynamic> && anot['duration'] is List) {
      final d = (anot['duration'] as List<dynamic>)
          .map((Object? e) => (e! as num).toDouble())
          .toList();
      if (d.length == geometria.length - 1) {
        var t = 0.0;
        nodos = <double>[0, for (final double x in d) t += x];
      }
    }
    final distancia = (ruta['distance'] as num?)?.toDouble() ?? inicio;
    GeoPunto? calle;
    var acceso = 0.0;
    final wl = waypointDestino?['location'];
    if (wl is List && wl.length >= 2 && wl[0] is num && wl[1] is num) {
      final c = GeoPunto((wl[1] as num).toDouble(), (wl[0] as num).toDouble());
      if (geo_.coordenadaValida(c)) {
        calle = c;
        acceso = geo_.distanciaM(c, destino);
      }
    }
    return TramoNavegacion(
      geometria: geometria,
      distanciaM: distancia,
      duracionS: (ruta['duration'] as num?)?.toDouble() ?? 0,
      pasos: pasos,
      incluyePeaje: peaje,
      etiqueta: etiqueta,
      destinoCalle: calle,
      accesoAPieM: acceso,
      duracionNodos: nodos,
    );
  }
}
