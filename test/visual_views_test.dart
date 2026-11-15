import 'package:http/http.dart' as http;
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_harness.dart';
import 'support/visual_harness.dart';

/// Pruebas visuales: cada vista se monta en celular (360x800) y escritorio
/// (1280x720), en claro y oscuro, y falla si hay desborde o texto cortado.

http.Response _datos(String metodo, String ruta) {
  if (ruta.startsWith('/camiones')) {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 1,
          'patente': 'AA1111',
          'marca': 'Hino',
          'modelo': '500 Serie Larga de Prueba',
          'anio': 2021,
          'capacidad_kg': '8000.00',
          'estado_operativo': 'en_ruta',
          'chofer_actual': <String, Object?>{
            'id': 5,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
          },
        },
      ],
    });
  }
  return jsonResponse(<String, Object?>{
    'data': <Object?>[
      <String, Object?>{
        'id': 7,
        'user_id': 9,
        'email': 'pedro.soto.muy.largo@ecoruta.test',
        'is_active': true,
        'nombre': 'Pedro Soto Muñoz de la Fuente',
        'telefono': '+56912345678',
        'licencia_clase': 'A4',
        'disponible': true,
        'camion_actual': <String, Object?>{'id': 1, 'patente': 'AA1111'},
      },
    ],
  });
}

void main() {
  testVisual('login', (tester, c) async {
    await pumpVisual(tester, c);
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('portal administrador: secciones y mantenedores', (
    tester,
    c,
  ) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final seccion in <String>[
      'Mapa',
      'Rutas',
      'KPI',
      'Camiones',
      'Choferes',
    ]) {
      await goToSection(tester, seccion);
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
  });

  testVisual('formularios de camión y chofer', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final (seccion, boton) in <(String, String)>[
      ('Camiones', 'Nuevo camión'),
      ('Choferes', 'Nuevo chofer'),
    ]) {
      await goToSection(tester, seccion);
      await tester.tap(find.text(boton));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expectComfortable(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testVisual('portal chofer: secciones', (tester, c) async {
    await pumpVisual(tester, c, role: 'chofer');
    for (final seccion in <String>['Mi ruta', 'Recolección']) {
      await goToSection(tester, seccion);
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
  });

  testVisual('configuración', (tester, c) async {
    await pumpVisual(tester, c, role: 'chofer');
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    // Las tres opciones de tema se ven completas.
    for (final t in <String>['Claro', 'Oscuro', 'Sistema']) {
      expect(find.text(t), findsOneWidget);
    }
  });
}
