import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/polyline.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import '../../support/ruta_fixture.dart';

void main() {
  test('decodifica la polilínea de ejemplo de Google', () {
    final puntos = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(puntos, hasLength(3));
    expect(puntos[0].latitud, closeTo(38.5, 1e-9));
    expect(puntos[0].longitud, closeTo(-120.2, 1e-9));
    expect(puntos[1].latitud, closeTo(40.7, 1e-9));
    expect(puntos[1].longitud, closeTo(-120.95, 1e-9));
    expect(puntos[2].latitud, closeTo(43.252, 1e-9));
    expect(puntos[2].longitud, closeTo(-126.453, 1e-9));
  });

  test('decodifica una polilínea de Temuco (coordenadas negativas)', () {
    // Tramo de una ruta real de la demo. Todos los puntos deben quedar en
    // Temuco; con `~` en dart2js salían latitudes de decenas de miles de grados.
    final puntos = decodePolyline(
      '~krkFbc`zLQFUHSL_@R_@Ti@\\g@`@IFGFIHKJILILMRKVITIXI\\M^Oh@GHGFK?IBKDGH'
      'GHGRAR@RDRHNGVITITGLEHMV',
    );
    expect(puntos.length, greaterThan(20));
    expect(puntos.first.latitud, closeTo(-38.7656, 1e-3));
    expect(puntos.first.longitud, closeTo(-72.5869, 1e-3));
    for (final p in puntos) {
      expect(p.latitud, inInclusiveRange(-38.8, -38.7));
      expect(p.longitud, inInclusiveRange(-72.7, -72.5));
    }
  });

  test('polyline.dart no usa `~` (distinto en web)', () {
    final fuente = File('lib/features/rutas/domain/polyline.dart')
        .readAsStringSync()
        .split('\n')
        .where((l) => !l.trimLeft().startsWith('//'));
    expect(fuente.any((l) => RegExp(r'~[(a-z]').hasMatch(l)), isFalse);
  });

  test('una polilínea incompleta lanza FormatException', () {
    expect(() => decodePolyline('_p~iF~'), throwsFormatException);
  });

  test('clasifica el porcentaje de llenado en los estados del dominio', () {
    final casos = <int, EstadoLlenado>{
      0: EstadoLlenado.vacio,
      10: EstadoLlenado.vacio,
      11: EstadoLlenado.bajo,
      40: EstadoLlenado.bajo,
      41: EstadoLlenado.medio,
      70: EstadoLlenado.medio,
      71: EstadoLlenado.alto,
      89: EstadoLlenado.alto,
      90: EstadoLlenado.lleno,
      100: EstadoLlenado.lleno,
      130: EstadoLlenado.lleno,
    };
    casos.forEach((int p, EstadoLlenado e) {
      expect(EstadoLlenado.fromPorcentaje(p), e, reason: '$p %');
    });
    expect(
      EstadoLlenado.values.where((EstadoLlenado e) => e.listoParaRecolectar),
      <EstadoLlenado>[EstadoLlenado.alto, EstadoLlenado.lleno],
    );
  });

  test('calcula el porcentaje desde la distancia del HC-SR04', () {
    int p(double d) => EstadoLlenado.porcentajeDesdeDistancia(
      distanciaCm: d,
      alturaContenedorCm: 150,
    );
    expect(p(150), 0);
    expect(p(15), 90);
    expect(p(0), 100);
    expect(p(200), 0); // Lectura fuera de rango.
    expect(p(-5), 100);
  });

  test('la ruta ordena las paradas y sobrevive a toJson/fromJson', () {
    final json =
        rutaActivaJson(paradaDosEstado: 'recolectado')['data']!
            as Map<String, dynamic>;
    final ruta = RutaActiva.fromJson(json);
    expect(ruta.paradas.map((Parada p) => p.orden), <int>[1, 2, 3]);
    expect(ruta.recolectadas, 1);
    expect(ruta.siguienteParada!.nombre, 'Condominio Los Pablos');
    expect(ruta.porcentajeExcluidos, closeTo(75, 1e-9));

    final copia = RutaActiva.fromJson(ruta.toJson());
    expect(copia.paradas.map((Parada p) => p.id), <int>[31, 32, 33]);
    expect(copia.paradas[1].estado, EstadoParada.recolectado);
    expect(copia.paradas[0].ubicacion.latitud, -38.718);
    expect(copia.camionPatente, 'KJTR-21');
    expect(copia.distanciaKm, 18.4);
  });
}
