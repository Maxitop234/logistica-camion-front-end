/// Formato chileno de los valores de los KPI: coma decimal, punto de miles y
/// la unidad que corresponde a cada cifra.
library;

import 'kpi_dashboard.dart';

/// Número con coma decimal y punto de miles ("1.234", "87,5"). Los enteros no
/// llevan decimales; [decimales] es el máximo que se muestra.
String numeroChileno(double v, {int decimales = 1}) {
  final negativo = v < 0;
  final fijo = v.abs().toStringAsFixed(decimales);
  final partes = fijo.split('.');
  final entero = partes.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (Match _) => '.',
  );
  final decimal = partes.length > 1 ? partes.last : '';
  final sinCeros = decimal.replaceFirst(RegExp(r'0+$'), '');
  final cuerpo = sinCeros.isEmpty ? entero : '$entero,$sinCeros';
  return negativo && cuerpo != '0' ? '-$cuerpo' : cuerpo;
}

/// Valor con su unidad: "$12.345", "87,5 %", "12,5 km", "3 camiones".
String formatearValorKpi(double v, String unidad) {
  final esPesos = unidad.startsWith(r'$');
  final decimales = esPesos || v.abs() >= 1000 ? 0 : 1;
  final numero = numeroChileno(v, decimales: decimales);
  if (esPesos) {
    // "$" y "$/punto" ya van rotulados en la tarjeta; "$/km" conserva su base.
    final base = unidad == r'$' || unidad == r'$/punto'
        ? ''
        : unidad.substring(1);
    return '\$$numero$base';
  }
  return unidad.isEmpty ? numero : '$numero $unidad';
}

/// Unidad de los puntos de la serie de tendencia: la que declara el propio
/// punto (p. ej. KPI-09 mide su acierto en %, no en camiones) o, si no la
/// declara, la del indicador.
String unidadDeSerie(IndicadorKpi k) {
  for (final ItemKpi i in k.seriesLinea) {
    if (i.unidad.isNotEmpty) {
      return i.unidad;
    }
  }
  return k.unidad;
}

/// Variación porcentual con signo: "+3,5 %", "-4,5 %".
String variacionPct(double pct) {
  final signo = pct > 0 ? '+' : '';
  return '$signo${numeroChileno(pct)} %';
}
