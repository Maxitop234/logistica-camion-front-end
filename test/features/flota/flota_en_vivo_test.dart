import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/admin_harness.dart';

const Size _alto = Size(1200, 2400);

Future<void> _abrirMapa(
  WidgetTester tester, {
  Map<String, Object> prefs = const <String, Object>{},
}) => pumpAdminSection(
  tester,
  'Mapa',
  (_, _) => jsonResponse(<String, Object?>{}),
  size: _alto,
  prefs: prefs,
);

void main() {
  testWidgets('el mapa de flota muestra camiones simulados por defecto', (
    tester,
  ) async {
    await _abrirMapa(tester);

    expect(
      find.text('Datos simulados: sin GPS ni sensores conectados'),
      findsNothing,
    );
    expect(find.text('En ruta: 3 / 4'), findsOneWidget);
    expect(find.text('Listos para recolectar: 3 / 7'), findsOneWidget);
    expect(find.text('Camiones (4)'), findsOneWidget);
    expect(find.text('Contenedores (7)'), findsOneWidget);
    // Lista de camiones, sin la de contenedores.
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);
    expect(find.text('Lleno · 93 %'), findsNothing);
  });

  testWidgets('el interruptor cambia la lista y lo recuerda', (tester) async {
    await _abrirMapa(tester);

    await tester.tap(find.text('Contenedores (7)'));
    await tester.pumpAndSettle();

    expect(find.text('Lleno · 93 %'), findsOneWidget);
    expect(find.text('Sensor sin reportar'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsNothing);
    // El mapa sigue mostrando camiones y contenedores (4 + 7 marcadores),
    // además de la atribución de OpenStreetMap y los controles de zoom.
    expect(
      tester.widget<EcoMap>(find.byType(EcoMap)).marcadores,
      hasLength(11),
    );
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

  testWidgets('el polling avanza cada 12 s y con el botón Actualizar', (
    tester,
  ) async {
    await _abrirMapa(
      tester,
      prefs: <String, Object>{'mapa_lista': 'contenedores'},
    );

    // Dos consultas del timer: el contenedor sube 1 %.
    await tester.pump(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));
    expect(find.text('Lleno · 94 %'), findsOneWidget);

    await tester.tap(find.text('Actualizar'));
    await tester.pump();
    await tester.tap(find.text('Actualizar'));
    await tester.pump();
    expect(find.text('Lleno · 95 %'), findsOneWidget);
  });

  testWidgets(
    'la rueda sobre el mapa hace zoom sin mover el scroll y fuera sí desplaza',
    (tester) async {
      // Ventana normal de escritorio para que la página tenga scroll vertical.
      await pumpAdminSection(
        tester,
        'Mapa',
        (_, _) => jsonResponse(<String, Object?>{}),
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
      await tester.tap(find.byTooltip('Acercar mapa'));
      await tester.pump();
      expect(zoomMapa(), 11.0);
      await tester.tap(find.byTooltip('Centrar mapa'));
      await tester.pump();
      expect(zoomMapa(), closeTo(zoomInicial, 0.2));

      // Rueda fuera del mapa (sobre el banner superior): sí mueve el scroll.
      final fueraDelMapa = tester.getCenter(
        find.text('Mapa GPS de Flota en Vivo'),
      );
      await tester.sendEventToBinding(raton.hover(fueraDelMapa));
      await tester.sendEventToBinding(raton.scroll(const Offset(0, 200)));
      await tester.pump();
      expect(scrollPagina().pixels, greaterThan(scrollInicial));
    },
  );
}
