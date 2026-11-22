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
  final plan = lineaSegura(planificada);
  final traza = lineaSegura(real);
  if (plan.length < 2 || !(pasoM > 0) || !pasoM.isFinite) {
    return const <List<GeoPunto>>[];
  }
  if (traza.length < 2) {
    return <List<GeoPunto>>[plan];
  }
  final acumReal = acumulado(traza);
  final muestras = _densificar(plan, pasoM);
  final resultado = <List<GeoPunto>>[];
  var actual = <GeoPunto>[];
  for (final GeoPunto p in muestras) {
    final seguido = proyectar(traza, acumReal, p).distanciaM <= umbralM;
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

/// Muestras máximas al densificar una línea (acota el costo de comparar).
const int maxMuestrasDensificar = 20000;

List<GeoPunto> _densificar(List<GeoPunto> linea, double pasoM) {
  final r = <GeoPunto>[linea.first];
  for (var i = 1; i < linea.length; i++) {
    final a = linea[i - 1];
    final b = linea[i];
    final d = distanciaM(a, b);
    final restantes = maxMuestrasDensificar - r.length;
    if (restantes <= 0) {
      break;
    }
    final n = d.isFinite
        ? (d / pasoM).ceilToDouble().clamp(1.0, restantes.toDouble()).toInt()
        : 1;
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
