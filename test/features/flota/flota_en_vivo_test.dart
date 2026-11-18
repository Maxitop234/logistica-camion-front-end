import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_schematic_map.dart';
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
    // El mapa sigue mostrando camiones y contenedores (4 + 7 marcadores).
    expect(
      tester.widget<EcoSchematicMap>(find.byType(EcoSchematicMap)).marcadores,
      hasLength(11),
    );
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
}
