import 'dart:math' as math;

import '../../rutas/domain/ruta_activa.dart';

const double _radioTierraM = 6371000;

double _rad(double g) => g * math.pi / 180;

/// Vértices máximos de una línea que se dibuja o se recorre por cuadro.
const int maxVerticesLinea = 5000;

/// Marcadores máximos que se dibujan en un mapa.
const int maxMarcadoresMapa = 1500;

/// Si [p] es una coordenada usable: finita, latitud en ±90° y longitud en
/// ±180°. Una coordenada inválida no se dibuja ni entra en cálculos.
bool coordenadaValida(GeoPunto p) =>
    p.latitud.isFinite &&
    p.longitud.isFinite &&
    p.latitud.abs() <= 90 &&
    p.longitud.abs() <= 180;

/// [puntos] sin las coordenadas inválidas (la misma lista si todas sirven).
List<GeoPunto> soloValidas(List<GeoPunto> puntos) =>
    puntos.every(coordenadaValida)
    ? puntos
    : <GeoPunto>[
        for (final GeoPunto p in puntos)
          if (coordenadaValida(p)) p,
      ];

/// [lista] reducida a como máximo [maximo] elementos repartidos de forma
/// pareja, conservando el primero y el último (la misma lista si ya cabe).
List<T> limitarCantidad<T>(List<T> lista, int maximo) {
  if (lista.length <= maximo || maximo < 2) {
    return lista.length <= maximo ? lista : lista.sublist(0, maximo);
  }
  final paso = (lista.length - 1) / (maximo - 1);
  return <T>[for (var i = 0; i < maximo; i++) lista[(i * paso).floor()]]
    ..[maximo - 1] = lista.last;
}

/// [linea] lista para dibujar o recorrer: solo coordenadas válidas y con a lo
/// sumo [maxVerticesLinea] vértices.
List<GeoPunto> lineaSegura(List<GeoPunto> linea) =>
    limitarCantidad(soloValidas(linea), maxVerticesLinea);

/// Distancia entre dos coordenadas, en metros (Haversine).
double distanciaM(GeoPunto a, GeoPunto b) {
  final dLat = _rad(b.latitud - a.latitud);
  final dLng = _rad(b.longitud - a.longitud);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(a.latitud)) *
          math.cos(_rad(b.latitud)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * _radioTierraM * math.asin(math.sqrt(h.toDouble().clamp(0, 1)));
}

/// Rumbo inicial de [a] hacia [b] en grados (0 = norte, sentido horario).
double rumboGrados(GeoPunto a, GeoPunto b) {
  final dLng = _rad(b.longitud - a.longitud);
  final y = math.sin(dLng) * math.cos(_rad(b.latitud));
  final x =
      math.cos(_rad(a.latitud)) * math.sin(_rad(b.latitud)) -
      math.sin(_rad(a.latitud)) * math.cos(_rad(b.latitud)) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// Metros acumulados al llegar a cada vértice de [linea] (el primero es 0).
List<double> acumulado(List<GeoPunto> linea) {
  final r = <double>[];
  var total = 0.0;
  for (var i = 0; i < linea.length; i++) {
    if (i > 0) {
      total += distanciaM(linea[i - 1], linea[i]);
    }
    r.add(total);
  }
  return r;
}

/// Resultado de proyectar un punto sobre una polilínea.
class Proyeccion {
  const Proyeccion({
    required this.distanciaM,
    required this.progresoM,
    required this.indice,
    required this.punto,
  });

  /// Distancia del punto a la línea.
  final double distanciaM;

  /// Metros recorridos sobre la línea hasta el punto más cercano.
  final double progresoM;

  /// Segmento (vértice inicial) donde cae la proyección.
  final int indice;

  /// Punto más cercano sobre la línea.
  final GeoPunto punto;
}

/// Punto más cercano de [linea] a [p]. [acum] es `acumulado(linea)`.
Proyeccion proyectar(List<GeoPunto> linea, List<double> acum, GeoPunto p) {
  if (linea.isEmpty) {
    return Proyeccion(
      distanciaM: double.infinity,
      progresoM: 0,
      indice: 0,
      punto: p,
    );
  }
  if (linea.length == 1) {
    return Proyeccion(
      distanciaM: distanciaM(linea.first, p),
      progresoM: 0,
      indice: 0,
      punto: linea.first,
    );
  }
  final cosLat = math.cos(_rad(p.latitud));
  // Metros locales (plano equirrectangular) respecto de p.
  double x(GeoPunto q) =>
      _rad(q.longitud - p.longitud) * cosLat * _radioTierraM;
  double y(GeoPunto q) => _rad(q.latitud - p.latitud) * _radioTierraM;

  var mejorD = double.infinity;
  var mejorT = 0.0;
  var mejorI = 0;
  for (var i = 0; i < linea.length - 1; i++) {
    final ax = x(linea[i]);
    final ay = y(linea[i]);
    final bx = x(linea[i + 1]);
    final by = y(linea[i + 1]);
    final dx = bx - ax;
    final dy = by - ay;
    final largo2 = dx * dx + dy * dy;
    final t = largo2 == 0
        ? 0.0
        : ((-ax * dx - ay * dy) / largo2).clamp(0.0, 1.0);
    final px = ax + dx * t;
    final py = ay + dy * t;
    final d = math.sqrt(px * px + py * py);
    if (d < mejorD) {
      mejorD = d;
      mejorT = t;
      mejorI = i;
    }
  }
  final a = linea[mejorI];
  final b = linea[mejorI + 1];
  final punto = GeoPunto(
    a.latitud + (b.latitud - a.latitud) * mejorT,
    a.longitud + (b.longitud - a.longitud) * mejorT,
  );
  return Proyeccion(
    distanciaM: mejorD,
    progresoM: acum[mejorI] + (acum[mejorI + 1] - acum[mejorI]) * mejorT,
    indice: mejorI,
    punto: punto,
  );
}

/// Punto de [linea] a [progresoM] metros del inicio (se acota a los extremos).
GeoPunto puntoEn(List<GeoPunto> linea, List<double> acum, double progresoM) {
  if (linea.isEmpty) {
    throw ArgumentError('línea vacía');
  }
  if (progresoM <= 0 || linea.length == 1) {
    return linea.first;
  }
  if (progresoM >= acum.last) {
    return linea.last;
  }
  var i = 0;
  while (i < acum.length - 2 && acum[i + 1] < progresoM) {
    i++;
  }
  final largo = acum[i + 1] - acum[i];
  final t = largo == 0 ? 0.0 : (progresoM - acum[i]) / largo;
  return GeoPunto(
    linea[i].latitud + (linea[i + 1].latitud - linea[i].latitud) * t,
    linea[i].longitud + (linea[i + 1].longitud - linea[i].longitud) * t,
  );
}

/// Parte de [linea] que queda por delante de [progresoM] (empieza en ese punto).
List<GeoPunto> desdeProgreso(
  List<GeoPunto> linea,
  List<double> acum,
  double progresoM,
) {
  if (linea.length < 2 || progresoM <= 0) {
    return linea;
  }
  if (progresoM >= acum.last) {
    return <GeoPunto>[linea.last];
  }
  var i = 0;
  while (i < acum.length - 2 && acum[i + 1] < progresoM) {
    i++;
  }
  return <GeoPunto>[puntoEn(linea, acum, progresoM), ...linea.sublist(i + 1)];
}

/// Tramo de la ruta planificada [planificada] que falta para llegar a
/// [destino]: parte de [posicion] (o, sin GPS, de [anterior], o del inicio) y
/// termina en la proyección de [destino]. Vacío si no hay tramo por delante.
List<GeoPunto> tramoActivoPlanificado(
  List<GeoPunto> planificada, {
  required GeoPunto destino,
  GeoPunto? posicion,
  GeoPunto? anterior,
}) {
  final linea = lineaSegura(planificada);
  if (linea.length < 2 || !coordenadaValida(destino)) {
    return const <GeoPunto>[];
  }
  GeoPunto? valida(GeoPunto? p) => p != null && coordenadaValida(p) ? p : null;
  final pos = valida(posicion);
  final ant = valida(anterior);
  final acum = acumulado(linea);
  final fin = proyectar(linea, acum, destino).progresoM;
  double inicioDe(GeoPunto? p) =>
      p == null ? 0 : proyectar(linea, acum, p).progresoM;
  var inicio = inicioDe(pos ?? ant);
  if (inicio >= fin) {
    inicio = inicioDe(ant);
  }
  if (!fin.isFinite || !inicio.isFinite || inicio >= fin) {
    return const <GeoPunto>[];
  }
  final desde = desdeProgreso(linea, acum, inicio);
  final acumDesde = acumulado(desde);
  final largo = fin - inicio;
  final r = <GeoPunto>[
    for (var i = 0; i < desde.length; i++)
      if (acumDesde[i] < largo) desde[i],
    puntoEn(desde, acumDesde, largo),
  ];
  return r.length < 2 ? const <GeoPunto>[] : r;
}
