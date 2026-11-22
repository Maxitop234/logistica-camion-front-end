import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/formato_kpi.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/kpi_dashboard.dart';

IndicadorKpi _kpi({
  required String unidad,
  List<ItemKpi> serie = const <ItemKpi>[],
}) => IndicadorKpi.fromJson(<String, dynamic>{
  'id': 'KPI-09',
  'unidad': unidad,
  'series_linea': <Object?>[
    for (final ItemKpi i in serie)
      <String, Object?>{
        'etiqueta': i.etiqueta,
        'valor': i.valor,
        'unidad': i.unidad,
      },
  ],
});

void main() {
  test('formato chileno: coma decimal y punto de miles', () {
    expect(numeroChileno(87.5), '87,5');
    expect(numeroChileno(100), '100');
    expect(numeroChileno(1234567), '1.234.567');
    expect(numeroChileno(-4.5), '-4,5');
    expect(numeroChileno(0.04), '0');
    expect(numeroChileno(12.34, decimales: 2), '12,34');
  });

  test('cada unidad se muestra bien', () {
    expect(formatearValorKpi(87.5, '%'), '87,5 %');
    expect(formatearValorKpi(100, '%'), '100 %');
    expect(formatearValorKpi(12345, r'$'), r'$12.345');
    expect(formatearValorKpi(12000, r'$/punto'), r'$12.000');
    expect(formatearValorKpi(450.4, r'$/km'), r'$450/km');
    expect(formatearValorKpi(3, 'camiones'), '3 camiones');
    expect(formatearValorKpi(12.5, 'km'), '12,5 km');
    expect(formatearValorKpi(1500, 'km'), '1.500 km');
    expect(formatearValorKpi(7.25, ''), '7,3');
  });

  test('la serie usa su propia unidad (KPI-09 en %, no en camiones)', () {
    final kpi09 = _kpi(
      unidad: 'camiones',
      serie: const <ItemKpi>[
        ItemKpi(etiqueta: '20-11', valor: 87.5, unidad: '%'),
        ItemKpi(etiqueta: '21-11', valor: 100, unidad: '%'),
      ],
    );
    expect(unidadDeSerie(kpi09), '%');
    expect(formatearValorKpi(87.5, unidadDeSerie(kpi09)), '87,5 %');
    expect(formatearValorKpi(100, unidadDeSerie(kpi09)), '100 %');
    // Sin unidad propia se usa la del indicador.
    expect(unidadDeSerie(_kpi(unidad: 'km')), 'km');
  });

  test('variación con signo y coma decimal', () {
    expect(variacionPct(3.5), '+3,5 %');
    expect(variacionPct(-4.5), '-4,5 %');
    expect(variacionPct(0), '0 %');
  });
}
