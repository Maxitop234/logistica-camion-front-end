import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/admin_harness.dart';
import 'support/ruta_fixture.dart';
import 'support/visual_harness.dart';

/// Pruebas visuales: cada vista se monta en celular (360x800) y escritorio
/// (1280x720), en claro y oscuro, y falla si hay desborde o texto cortado.

http.Response _datos(String metodo, String ruta) {
  // Rutas y KPI aún no existen en el backend: se ven con datos de ejemplo.
  if (ruta.startsWith('/rutas') || ruta.startsWith('/kpis')) {
    return jsonResponse(<String, Object?>{'message': 'Not found'}, 404);
  }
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

  testVisual('mapa con lista de contenedores', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'administrador',
      handler: _datos,
      prefs: <String, Object>{'mapa_lista': 'contenedores'},
    );
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('KPI con selección parcial', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'administrador',
      handler: _datos,
      prefs: <String, Object>{'kpis_visibles': 'KPI-04'},
    );
    await goToSection(tester, 'KPI');
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('rutas: ruta generada y detalle', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    await goToSection(tester, 'Rutas');
    // Ruta generada (el camión de prueba está en ruta, así que se usa el
    // detalle de una ruta del listado).
    await tester.ensureVisible(find.text('Ver detalle').first);
    await tester.tap(find.text('Ver detalle').first);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
  });

  testVisual('diálogos de desactivación con motivo', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final (seccion, tooltip) in <(String, String)>[
      ('Camiones', 'Desactivar AA1111'),
      ('Choferes', 'Desactivar Pedro Soto Muñoz de la Fuente'),
    ]) {
      await goToSection(tester, seccion);
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      // Con el mensaje de error visible (caso más alto).
      await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expectComfortable(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testVisual('portal chofer: secciones con ruta en curso', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, ruta) => ruta == '/chofer/ruta-activa'
          ? jsonResponse(
              rutaActivaJson(
                estado: 'en_curso',
                paradaDosEstado: 'recolectado',
              ),
            )
          : jsonResponse(<String, Object?>{'message': 'ok'}),
    );
    for (final seccion in <String>['Mi ruta', 'Recolección']) {
      await goToSection(tester, seccion);
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
    // Diálogo para confirmar una recolección.
    await tester.tap(find.text('Recolectado').first);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testVisual('portal chofer: ruta planificada y sin ruta', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, _) => jsonResponse(rutaActivaJson()),
    );
    expectNoClippedText(tester);
    expectComfortable(tester);

    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, _) => jsonResponse(<String, Object?>{'data': null}),
    );
    expectNoClippedText(tester);
    expectComfortable(tester);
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
