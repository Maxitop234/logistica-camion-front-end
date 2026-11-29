import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/admin_harness.dart';

const List<Map<String, Object?>> _sectores = <Map<String, Object?>>[
  <String, Object?>{
    'id': 3,
    'nombre': 'Labranza',
    'dias_recoleccion': <int>[4],
    'dias_recoleccion_nombres': <String>['jueves'],
    'periodicidad_semanal': 1,
    'puntos_esperados': 40,
    'activo': true,
  },
  <String, Object?>{
    'id': 9,
    'nombre': 'Las Quilas, centro',
    'dias_recoleccion': <int>[2, 5],
    'dias_recoleccion_nombres': <String>['martes', 'viernes'],
    'periodicidad_semanal': 2,
    'puntos_esperados': 31,
    'activo': true,
  },
];

Map<String, Object?> _punto({
  int id = 1,
  String nombre = 'Condominio Los Avellanos',
  int? sectorId = 9,
  String? sector = 'Las Quilas, centro',
  String? estado,
  int? porcentaje,
}) => <String, Object?>{
  'id': id,
  'nombre': nombre,
  'nombre_automatico': false,
  'direccion': 'Los Avellanos 1554, Temuco',
  'tipo_punto': 'condominio',
  'sector_id': sectorId,
  'sector': sector,
  'sector_resuelto': sector ?? 'Sin sector',
  'latitud': -38.749784,
  'longitud': -72.609664,
  'porcentaje_llenado': porcentaje,
  'estado_llenado': estado,
  'estado_vigente': estado != null,
  'origen_actualizacion': 'manual',
  'altura_contenedor_cm': 120.0,
  'tiene_sensor': false,
  'activo': true,
  'lecturas': <Object?>[],
};

/// Servidor simulado: puntos, sectores y alta o edición de un punto.
http.Response Function(String, String) _servidor(
  List<Map<String, Object?>> puntos,
) => (String metodo, String ruta) {
  if (metodo == 'GET' && ruta == '/puntos') {
    return jsonResponse(<String, Object?>{'data': puntos});
  }
  if (metodo == 'GET' && ruta == '/sectores') {
    return jsonResponse(<String, Object?>{'data': _sectores});
  }
  if (metodo == 'GET' && ruta == '/puntos/1') {
    return jsonResponse(<String, Object?>{'data': puntos.first});
  }
  if (metodo == 'POST' && ruta == '/puntos') {
    final nuevo = _punto(id: 2, nombre: 'Punto nuevo', sectorId: 3);
    puntos.add(nuevo);
    return jsonResponse(<String, Object?>{'data': nuevo}, 201);
  }
  if (metodo == 'PUT' && ruta == '/puntos/1') {
    return jsonResponse(<String, Object?>{'data': puntos.first});
  }
  return jsonResponse(<String, Object?>{});
};

Future<void> _abrirNuevoPunto(WidgetTester tester) async {
  await tester.tap(find.text('Nuevo punto'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Elegir centro'));
  await tester.pumpAndSettle();
  expect(find.text('Nuevo punto de reciclaje'), findsOneWidget);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nombre del punto'),
    'Punto nuevo',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Dirección o referencia'),
    'Volcán Copahue 0460, Labranza',
  );
}

Map<String, dynamic> _cuerpo(RequestLog log, String metodo) =>
    log.bodies[log.lines
        .where((String l) => !l.startsWith('GET'))
        .toList()
        .indexWhere((String l) => l.startsWith(metodo))];

void main() {
  testWidgets(
    'al crear se elige un sector real y se envia sector_id sin nivel',
    (WidgetTester tester) async {
      final log = await pumpAdminSection(
        tester,
        'Mapa',
        _servidor(<Map<String, Object?>>[_punto()]),
        size: const Size(1280, 1400),
        prefs: const <String, Object>{
          'mapa_lista': 'contenedores',
          // Todos los sectores: la prueba no depende del día de la semana.
          'mapa_filtro_sector': 'todos',
        },
      );

      await _abrirNuevoPunto(tester);
      expect(log.lines, contains('GET /sectores?activo=1'));

      // Abre el selector (hoy en "Automático") y elige Labranza.
      await tester.ensureVisible(
        find.text('Automático (el más cercano, queda por revisar)'),
      );
      await tester.tap(
        find.text('Automático (el más cercano, queda por revisar)'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Las Quilas, centro · martes y viernes'),
        findsOneWidget,
      );
      await tester.tap(find.text('Labranza · jueves'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Crear punto'));
      await tester.pumpAndSettle();

      final cuerpo = _cuerpo(log, 'POST /puntos');
      expect(cuerpo['sector_id'], 3);
      expect(cuerpo.containsKey('sector'), isFalse);
      expect(cuerpo.containsKey('porcentaje_llenado'), isFalse);
    },
  );

  testWidgets('en modo automatico no se envia sector y el nivel es opcional', (
    WidgetTester tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'Mapa',
      _servidor(<Map<String, Object?>>[_punto()]),
      size: const Size(1280, 1400),
      prefs: const <String, Object>{
        'mapa_lista': 'contenedores',
        // Todos los sectores: la prueba no depende del día de la semana.
        'mapa_filtro_sector': 'todos',
      },
    );

    await _abrirNuevoPunto(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nivel (%)'),
      '120',
    );
    await tester.tap(find.text('Crear punto'));
    await tester.pumpAndSettle();
    expect(find.text('Entre 0 y 100'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nivel (%)'),
      '35',
    );
    await tester.tap(find.text('Crear punto'));
    await tester.pumpAndSettle();

    final cuerpo = _cuerpo(log, 'POST /puntos');
    expect(cuerpo.containsKey('sector_id'), isFalse);
    expect(cuerpo['porcentaje_llenado'], 35);
  });

  testWidgets(
    'editar un punto sin medicion no envia nivel y conserva su sector',
    (WidgetTester tester) async {
      final log = await pumpAdminSection(
        tester,
        'Mapa',
        _servidor(<Map<String, Object?>>[_punto()]),
        size: const Size(1280, 1400),
        prefs: const <String, Object>{
          'mapa_lista': 'contenedores',
          // Todos los sectores: la prueba no depende del día de la semana.
          'mapa_filtro_sector': 'todos',
        },
      );

      await tester.ensureVisible(find.text('Condominio Los Avellanos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Condominio Los Avellanos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Editar punto'));
      await tester.tap(find.text('Editar punto'));
      await tester.pumpAndSettle();

      expect(find.text('Editar punto de reciclaje'), findsOneWidget);
      expect(
        find.text('Las Quilas, centro · martes y viernes'),
        findsOneWidget,
      );
      final nivel = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Nivel (%)'),
      );
      expect(nivel.controller?.text, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre del punto'),
        'Condominio Los Avellanos II',
      );
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();

      final cuerpo = _cuerpo(log, 'PUT /puntos/1');
      expect(cuerpo['nombre'], 'Condominio Los Avellanos II');
      expect(cuerpo['sector_id'], 9);
      expect(cuerpo.containsKey('porcentaje_llenado'), isFalse);
    },
  );
}
