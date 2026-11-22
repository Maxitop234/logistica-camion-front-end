import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import '../../support/ruta_fixture.dart';

void main() {
  test('el código del chofer no usa `~` ni `>>>` (distintos en web)', () {
    // En dart2js `~` y `>>>` operan sobre enteros sin signo de 32 bits: la
    // polilínea de Temuco salía con latitudes de miles de grados. Las pruebas
    // de la polilínea en sí están en `polyline_test.dart` (corren en web).
    // `dart format` deja espacios alrededor del operador `>>>`; sin ellos
    // es el cierre de un genérico (`List<Map<A, B>>>`).
    final prohibido = RegExp(r'~[(a-zA-Z_]|\s>>>=?\s');
    final carpetas = <String>[
      'lib/features/rutas',
      'lib/features/navegacion',
      'lib/features/driver',
      'lib/features/desvios',
      'lib/core/widgets',
    ];
    final hallazgos = <String>[
      for (final c in carpetas)
        for (final f in Directory(
          c,
        ).listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart'))
            for (final (i, l) in f.readAsLinesSync().indexed)
              if (!l.trimLeft().startsWith('//') && prohibido.hasMatch(l))
                '${f.path}:${i + 1}',
    ];
    expect(hallazgos, isEmpty);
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
