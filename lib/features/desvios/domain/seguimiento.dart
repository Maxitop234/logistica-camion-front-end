import 'dart:math' as math;

import '../../navegacion/domain/geo.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Tramos de la ruta [planificada] que la traza [real] no recorrió: los que
/// quedan a más de [umbralM] de toda la traza (incluye lo que aún falta
/// recorrer en una ruta en curso). Devuelve polilíneas para dibujar.
List<List<GeoPunto>> tramosNoSeguidos(
  List<GeoPunto> planificada,
  List<GeoPunto> real, {
  double umbralM = 40,
  double pasoM = 15,
}) {
  if (planificada.length < 2) {
    return const <List<GeoPunto>>[];
  }
  if (real.length < 2) {
    return <List<GeoPunto>>[planificada];
  }
  final acumReal = acumulado(real);
  final muestras = _densificar(planificada, pasoM);
  final resultado = <List<GeoPunto>>[];
  var actual = <GeoPunto>[];
  for (final GeoPunto p in muestras) {
    final seguido = proyectar(real, acumReal, p).distanciaM <= umbralM;
    if (seguido) {
      if (actual.length >= 2) {
        resultado.add(actual);
      }
      actual = <GeoPunto>[];
    } else {
      actual.add(p);
    }
  }
  if (actual.length >= 2) {
    resultado.add(actual);
  }
  return resultado;
}

List<GeoPunto> _densificar(List<GeoPunto> linea, double pasoM) {
  final r = <GeoPunto>[linea.first];
  for (var i = 1; i < linea.length; i++) {
    final a = linea[i - 1];
    final b = linea[i];
    final n = math.max(1, (distanciaM(a, b) / pasoM).ceil());
    for (var k = 1; k <= n; k++) {
      final t = k / n;
      r.add(
        GeoPunto(
          a.latitud + (b.latitud - a.latitud) * t,
          a.longitud + (b.longitud - a.longitud) * t,
        ),
      );
    }
  }
  return r;
}
