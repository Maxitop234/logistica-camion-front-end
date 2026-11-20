import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/widgets/eco_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/admin_harness.dart';

const Size _alto = Size(1200, 2400);

List<Map<String, Object?>> _puntosBase() => <Map<String, Object?>>[
  <String, Object?>{
    'id': 1,
    'nombre': 'Condominio Los Robles',
    'direccion': 'Av. Alemania 1050',
    'tipo_punto': 'condominio',
    'latitud': -38.7365,
    'longitud': -72.602,
    'porcentaje_llenado': 93,
    'estado_llenado': 'lleno',
    'origen_actualizacion': 'sensor_iot',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': true,
    'sensor_codigo': 'ESP32-ROBLES',
    'bateria_voltaje': 3.88,
    'activo': true,
    'lecturas': <Object?>[],
  },
  <String, Object?>{
    'id': 2,
    'nombre': 'Punto Reciclaje Plaza Aníbal Pinto',
    'direccion': 'Prat con Claro Solar',
    'tipo_punto': 'calle',
    'latitud': -38.7397,
    'longitud': -72.5901,
    'porcentaje_llenado': 80,
    'estado_llenado': 'alto',
    'origen_actualizacion': 'manual',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': false,
    'activo': true,
    'lecturas': <Object?>[],
  },
  <String, Object?>{
    'id': 3,
    'nombre': 'Condominio Parque Estadio',
    'direccion': 'Av. Pablo Neruda 01800',
    'tipo_punto': 'condominio',
    'latitud': -38.7421,
    'longitud': -72.615,
    'porcentaje_llenado': 35,
    'estado_llenado': 'bajo',
    'origen_actualizacion': 'manual',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': false,
    'activo': true,
    'lecturas': <Object?>[],
  },
];

http.Response _handlerMapa(String metodo, String ruta) {
  if (ruta == '/puntos') {
    return jsonResponse(<String, Object?>{'data': _puntosBase()});
  }
  return jsonResponse(<String, Object?>{});
}

Future<void> _abrirMapa(
  WidgetTester tester, {
  Map<String, Object> prefs = const <String, Object>{},
  http.Response Function(String metodo, String ruta)? handler,
}) => pumpAdminSection(
  tester,
  'Mapa',
  handler ?? _handlerMapa,
  size: _alto,
  prefs: prefs,
);

void main() {
  testWidgets('el mapa de flota muestra camiones y puntos reales de la API', (
    tester,
  ) async {
    await _abrirMapa(tester);

    expect(
      find.text('Datos simulados: sin GPS ni sensores conectados'),
      findsNothing,
    );
    expect(find.text('En ruta: 3 / 4'), findsOneWidget);
    expect(find.text('Listos para recolectar: 2 / 3'), findsOneWidget);
    expect(find.text('Camiones (4)'), findsOneWidget);
    expect(find.text('Contenedores (3)'), findsOneWidget);
    expect(find.text('Nuevo punto'), findsOneWidget);
    // Lista de camiones, sin la de contenedores.
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);
    expect(find.text('Lleno · 93 %'), findsNothing);
  });

  testWidgets('el interruptor cambia la lista y lo recuerda', (tester) async {
    await _abrirMapa(tester);

    await tester.tap(find.text('Contenedores (3)'));
    await tester.pumpAndSettle();

    expect(find.text('Lleno · 93 %'), findsOneWidget);
    expect(find.text('IoT · ESP32-ROBLES'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsNothing);
    // El mapa muestra camiones y puntos reales (4 + 3 marcadores),
    // además de la atribución de OpenStreetMap y los controles de zoom.
    expect(tester.widget<EcoMap>(find.byType(EcoMap)).marcadores, hasLength(7));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.byTooltip('Acercar mapa'), findsOneWidget);
    expect(find.byTooltip('Alejar mapa'), findsOneWidget);
    expect(find.byTooltip('Centrar mapa'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('mapa_lista'), 'contenedores');

    await tester.tap(find.text('Camiones (4)'));
    await tester.pumpAndSettle();
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);
    expect(prefs.getString('mapa_lista'), 'camiones');
  });

  testWidgets('abre con la lista guardada', (tester) async {
    await _abrirMapa(
      tester,
      prefs: <String, Object>{'mapa_lista': 'contenedores'},
    );
    expect(find.text('Lleno · 93 %'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsNothing);
  });

  testWidgets('el botón Actualizar recarga los puntos reales desde la API', (
    tester,
  ) async {
    var llamadasPuntos = 0;
    await _abrirMapa(
      tester,
      prefs: <String, Object>{'mapa_lista': 'contenedores'},
      handler: (String metodo, String ruta) {
        if (ruta == '/puntos') {
          llamadasPuntos++;
          final lista = _puntosBase();
          if (llamadasPuntos > 1) {
            lista.first['porcentaje_llenado'] = 96;
          }
          return jsonResponse(<String, Object?>{'data': lista});
        }
        return jsonResponse(<String, Object?>{});
      },
    );

    expect(find.text('Lleno · 93 %'), findsOneWidget);
    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();
    expect(find.text('Lleno · 96 %'), findsOneWidget);
    expect(llamadasPuntos, greaterThanOrEqualTo(2));
  });

  testWidgets(
    'la rueda sobre el mapa hace zoom sin mover el scroll y fuera sí desplaza',
    (tester) async {
      // Ventana normal de escritorio para que la página tenga scroll vertical.
      await pumpAdminSection(
        tester,
        'Mapa',
        _handlerMapa,
        size: const Size(1280, 720),
      );

      double zoomMapa() => tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera
          .zoom;

      ScrollPosition scrollPagina() => tester
          .state<ScrollableState>(
            find.ancestor(
              of: find.byType(EcoMap),
              matching: find.byType(Scrollable),
            ),
          )
          .position;

      final zoomInicial = zoomMapa();
      final scrollInicial = scrollPagina().pixels;
      // Punto visible dentro del área del mapa (con ZoomedView activo en 1280x720).
      final puntoEnMapa =
          tester.getTopLeft(find.byType(EcoMap)) + const Offset(120, 60);
      final raton = TestPointer(1, PointerDeviceKind.mouse);

      // Rueda hacia adelante (dy < 0) sobre el mapa: acerca y no mueve la página.
      await tester.sendEventToBinding(raton.hover(puntoEnMapa));
      await tester.sendEventToBinding(raton.scroll(const Offset(0, -100)));
      await tester.pump();
      final zoomAcercado = zoomMapa();
      expect(zoomAcercado, greaterThan(zoomInicial));
      expect(scrollPagina().pixels, scrollInicial);

      // Rueda hacia atrás (dy > 0) sobre el mapa: aleja y no mueve la página.
      await tester.sendEventToBinding(raton.scroll(const Offset(0, 100)));
      await tester.pump();
      expect(zoomMapa(), lessThan(zoomAcercado));
      expect(scrollPagina().pixels, scrollInicial);

      // Respeta los límites de zoom aunque se gire muchas veces la rueda.
      for (var i = 0; i < 20; i++) {
        await tester.sendEventToBinding(raton.scroll(const Offset(0, -200)));
      }
      await tester.pump();
      expect(zoomMapa(), 18.0);
      expect(scrollPagina().pixels, scrollInicial);

      for (var i = 0; i < 20; i++) {
        await tester.sendEventToBinding(raton.scroll(const Offset(0, 200)));
      }
      await tester.pump();
      expect(zoomMapa(), 10.0);
      expect(scrollPagina().pixels, scrollInicial);

      // Los botones + y Centrar siguen funcionando.
      await tester.ensureVisible(find.byTooltip('Acercar mapa'));
      await tester.tap(find.byTooltip('Acercar mapa'));
      await tester.pump();
      expect(zoomMapa(), 11.0);
      await tester.ensureVisible(find.byTooltip('Centrar mapa'));
      await tester.tap(find.byTooltip('Centrar mapa'));
      await tester.pump();
      expect(zoomMapa(), closeTo(zoomInicial, 0.2));

      // Rueda fuera del mapa (sobre el banner superior): sí mueve el scroll.
      await tester.ensureVisible(find.text('Mapa GPS de Flota en Vivo'));
      await tester.pump();
      final scrollAntesFuera = scrollPagina().pixels;
      final fueraDelMapa = tester.getCenter(
        find.text('Mapa GPS de Flota en Vivo'),
      );
      await tester.sendEventToBinding(raton.hover(fueraDelMapa));
      await tester.sendEventToBinding(raton.scroll(const Offset(0, 200)));
      await tester.pump();
      expect(scrollPagina().pixels, greaterThan(scrollAntesFuera));
    },
  );
}
