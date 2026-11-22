// Datos malos (coordenadas no finitas, fuera de rango o absurdamente
// lejanas) nunca deben colgar el mapa ni la navegación. Sin `dart:io`: corre
// también con `flutter test --platform chrome`.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Epsg3857, MapCamera;
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:logistica_camion_front_end/features/desvios/domain/seguimiento.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/geo.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/instrucciones.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/tramo_navegacion.dart';
import 'package:logistica_camion_front_end/features/navegacion/presentation/capa_ruta_navegacion.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

/// Canvas que cuenta los trazados y aborta si pasan de [limite]: sin el tope
/// de flechas, la ruta con coordenadas absurdas pedía millones de trazados
/// (en web, hasta agotar la memoria de CanvasKit).
class _CanvasContador implements Canvas {
  _CanvasContador(this.limite);

  final int limite;
  int trazados = 0;

  @override
  void drawPath(Path path, Paint paint) {
    if (++trazados > limite) {
      throw StateError('Se pidieron más de $limite trazados en un cuadro');
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

MapCamera _camara({double zoom = 16}) => MapCamera(
  crs: const Epsg3857(),
  center: const LatLng(-38.74, -72.60),
  zoom: zoom,
  rotation: 0,
  nonRotatedSize: const Size(400, 800),
);

PintorRutaNavegacion _pintor(
  List<GeoPunto> planificada, {
  List<GeoPunto> activa = const <GeoPunto>[],
  List<GeoPunto> aPie = const <GeoPunto>[],
  double zoom = 16,
}) => PintorRutaNavegacion(
  camara: _camara(zoom: zoom),
  planificada: planificada,
  activa: activa,
  accesoAPie: aPie,
  colorActivo: Colors.blue,
  colorTenue: Colors.grey,
  colorBorde: Colors.white,
  fase: const AlwaysStoppedAnimation<double>(0.5),
);

void main() {
  group('coordenadas', () {
    test('valida finitas y dentro de rango', () {
      expect(coordenadaValida(const GeoPunto(-38.7, -72.6)), isTrue);
      expect(coordenadaValida(const GeoPunto(double.nan, -72.6)), isFalse);
      expect(coordenadaValida(const GeoPunto(-38.7, double.infinity)), isFalse);
      expect(coordenadaValida(const GeoPunto(42949.6, -72.6)), isFalse);
      expect(coordenadaValida(const GeoPunto(-38.7, 181)), isFalse);
    });

    test('soloValidas conserva la misma lista si todo sirve', () {
      const linea = <GeoPunto>[GeoPunto(-38.7, -72.6), GeoPunto(-38.8, -72.6)];
      expect(identical(soloValidas(linea), linea), isTrue);
      expect(
        soloValidas(const <GeoPunto>[
          GeoPunto(-38.7, -72.6),
          GeoPunto(double.nan, 0),
          GeoPunto(-38.8, -72.6),
        ]),
        hasLength(2),
      );
    });

    test('limitarCantidad conserva extremos y respeta el tope', () {
      final lista = List<int>.generate(100001, (int i) => i);
      final r = limitarCantidad(lista, 1000);
      expect(r, hasLength(1000));
      expect(r.first, 0);
      expect(r.last, 100000);
      expect(limitarCantidad(<int>[1, 2, 3], 10), <int>[1, 2, 3]);
    });

    test('el tramo activo ignora posiciones y líneas inválidas', () {
      const linea = <GeoPunto>[
        GeoPunto(-38.70, -72.60),
        GeoPunto(double.nan, double.nan),
        GeoPunto(-38.70, -72.59),
      ];
      final tramo = tramoActivoPlanificado(
        linea,
        destino: const GeoPunto(-38.70, -72.59),
        posicion: const GeoPunto(double.nan, 0),
      );
      expect(tramo, isNotEmpty);
      expect(tramo.every(coordenadaValida), isTrue);
      expect(
        tramoActivoPlanificado(
          linea,
          destino: const GeoPunto(double.infinity, 0),
        ),
        isEmpty,
      );
    });
  });

  group('textos con números no finitos', () {
    test('distancia y duración muestran un guion', () {
      expect(distanciaLegible(double.nan), '—');
      expect(distanciaLegible(double.infinity), '—');
      expect(duracionLegible(double.nan), '—');
      expect(duracionLegible(double.negativeInfinity), '—');
      expect(duracionLegible(600), '10 min');
    });
  });

  group('OSRM', () {
    test('descarta coordenadas inválidas de la geometría', () {
      final tramo = TramoNavegacion.desdeOsrm(<String, dynamic>{
        'distance': 100.0,
        'duration': 20.0,
        'geometry': <String, dynamic>{
          'coordinates': <dynamic>[
            <dynamic>[-72.60, -38.70],
            <dynamic>[999, 999],
            <dynamic>['x', null],
            <dynamic>[-72.59, -38.70],
          ],
        },
      }, destino: const GeoPunto(-38.70, -72.59));
      expect(tramo, isNotNull);
      expect(tramo!.geometria, hasLength(2));
      expect(tramo.largoGeometriaM.isFinite, isTrue);
    });

    test('sin dos coordenadas válidas no hay tramo', () {
      final tramo = TramoNavegacion.desdeOsrm(<String, dynamic>{
        'geometry': <String, dynamic>{
          'coordinates': <dynamic>[
            <dynamic>[-72.60, -38.70],
            <dynamic>[double.nan, 0],
          ],
        },
      }, destino: const GeoPunto(-38.70, -72.59));
      expect(tramo, isNull);
    });
  });

  group('desvíos', () {
    test('densificar una línea enorme tiene un tope', () {
      // De Temuco a Tokio con paso de 15 m serían ~1,2 millones de muestras.
      final r = tramosNoSeguidos(
        const <GeoPunto>[GeoPunto(-38.7, -72.6), GeoPunto(35.6, 139.7)],
        const <GeoPunto>[GeoPunto(-38.7, -72.6), GeoPunto(-38.71, -72.6)],
      );
      final muestras = r.fold<int>(
        0,
        (int a, List<GeoPunto> t) => a + t.length,
      );
      expect(muestras, lessThanOrEqualTo(maxMuestrasDensificar));
    });

    test('un paso de cero no cuelga', () {
      expect(
        tramosNoSeguidos(
          const <GeoPunto>[GeoPunto(-38.7, -72.6), GeoPunto(-38.8, -72.6)],
          const <GeoPunto>[GeoPunto(-38.7, -72.6), GeoPunto(-38.71, -72.6)],
          pasoM: 0,
        ),
        isEmpty,
      );
    });
  });

  group('capa de la ruta', () {
    void pintar(PintorRutaNavegacion p, Canvas canvas) =>
        p.paint(canvas, const Size(400, 800));

    test('la ruta mal decodificada en web no pide trazados sin fin', () {
      // Así llegaban las coordenadas con el `~` de dart2js: latitudes que se
      // acumulaban de a ~42 949° por vértice. Antes del arreglo cada cuadro
      // pedía millones de flechas.
      final rota = <GeoPunto>[
        for (var i = 1; i <= 50; i++)
          GeoPunto(-38.76 + 42949.67 * i, -72.58 + 42949.67 * i),
      ];
      final p = _pintor(rota, activa: rota);
      final canvas = _CanvasContador(5000);
      pintar(p, canvas);
      expect(p.flechasDibujadas, 0);
    });

    test('una ruta válida pero enorme acota las flechas al zoom máximo', () {
      // Temuco–Santiago–Tokio a zoom 19: millones de píxeles de largo.
      const lejana = <GeoPunto>[
        GeoPunto(-38.74, -72.60),
        GeoPunto(-33.45, -70.66),
        GeoPunto(35.6, 139.7),
        GeoPunto(-38.74, -72.61),
      ];
      final p = _pintor(lejana, activa: lejana, aPie: lejana, zoom: 19);
      final canvas = _CanvasContador(
        2 * PintorRutaNavegacion.maxFlechas +
            PintorRutaNavegacion.maxPasos +
            10,
      );
      final reloj = Stopwatch()..start();
      pintar(p, canvas);
      expect(
        p.flechasDibujadas,
        lessThanOrEqualTo(2 * PintorRutaNavegacion.maxFlechas),
      );
      expect(reloj.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('una ruta normal sigue dibujando flechas en pantalla', () {
      const linea = <GeoPunto>[
        GeoPunto(-38.745, -72.60),
        GeoPunto(-38.735, -72.60),
      ];
      final grabadora = ui.PictureRecorder();
      final p = _pintor(linea, activa: linea);
      pintar(p, Canvas(grabadora));
      grabadora.endRecording().dispose();
      expect(p.flechasDibujadas, greaterThan(4));
    });
  });
}
