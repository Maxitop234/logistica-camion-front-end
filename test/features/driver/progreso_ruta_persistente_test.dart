import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/features/driver/data/gps_location_source.dart';
import 'package:logistica_camion_front_end/features/navegacion/presentation/navegacion_screen.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';
import '../navegacion/osrm_fixture.dart';

/// Backend con memoria: lo que se sincroniza queda recolectado en la
/// siguiente consulta de la ruta activa, como hace el servidor real.
class _BackendConEstado {
  final Set<int> recolectados = <int>{};
  final List<Uri> osrm = <Uri>[];
  bool sinRed = false;

  http.Client get client => MockClient((http.Request r) async {
    if (r.url.host.contains('osrm')) {
      osrm.add(r.url);
      return http.Response(jsonEncode(osrmEjemplo()), 200);
    }
    if (sinRed) {
      throw http.ClientException('Network is unreachable');
    }
    final ruta = r.url.path.replaceFirst('/api/v1', '');
    if (ruta == '/chofer/ruta-activa') {
      final json = rutaActivaJson(estado: 'en_curso');
      final paradas =
          (json['data']! as Map<String, Object?>)['paradas']! as List<Object?>;
      for (final Object? p in paradas) {
        final m = p! as Map<String, Object?>;
        final puntoId = (m['punto']! as Map<String, Object?>)['id'];
        if (recolectados.contains(puntoId)) {
          m['estado_parada'] = 'recolectado';
        }
      }
      return jsonResponse(json);
    }
    if (ruta.endsWith('/sincronizar-lote')) {
      final cuerpo = jsonDecode(r.body) as Map<String, dynamic>;
      for (final Object? e in cuerpo['recolecciones'] as List<dynamic>) {
        recolectados.add((e! as Map<String, dynamic>)['punto_id'] as int);
      }
    }
    return jsonResponse(<String, Object?>{'message': 'ok'});
  });
}

final LecturaGps _lectura = LecturaGps(
  latitud: -38.70,
  longitud: -72.60,
  velocidadKmh: 0,
  capturadoEn: DateTime(2026, 11, 22, 9),
);

Future<void> _abrir(
  WidgetTester tester,
  _BackendConEstado backend,
  AppDatabase db,
) => pumpApp(
  tester,
  client: backend.client,
  database: db,
  gpsLocationSource: FakeGpsLocationSource(lecturaInicial: _lectura),
  prefs: <String, Object>{
    'auth_token': '1|abc',
    'auth_role': 'chofer',
    'auth_email': 'chofer@ecoruta.test',
  },
);

Future<void> _marcarPrimera(WidgetTester tester) async {
  final boton = find.widgetWithText(FilledButton, 'Recolectado').first;
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
  await tester.pumpAndSettle();
}

Future<void> _iniciarNavegacion(WidgetTester tester) async {
  final boton = find.text('Iniciar navegación');
  await tester.ensureVisible(boton);
  await tester.pumpAndSettle();
  await tester.tap(boton);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Coordenada de la parada 2 en el fixture (la pedida a OSRM como destino).
const String _destinoParadaDos = '-72.585000,-38.740000';
const String _destinoParadaUno = '-72.605000,-38.718000';

void main() {
  testWidgets('marcar parada, salir y volver: la navegación sigue en la 2', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final backend = _BackendConEstado();
    await _abrir(tester, backend, db);

    await _marcarPrimera(tester);
    expect(find.text('Parada 2 de 3'), findsOneWidget);

    await _iniciarNavegacion(tester);
    expect(find.byType(NavegacionScreen), findsOneWidget);
    expect(find.textContaining('2 paradas restantes'), findsOneWidget);
    final pedidos = backend.osrm.map((Uri u) => u.path).join(' ');
    expect(pedidos, contains(_destinoParadaDos));
    expect(pedidos, isNot(contains(_destinoParadaUno)));

    // Sale de la navegación y vuelve a entrar.
    await tester.tap(find.byTooltip('Salir de la navegación'));
    await tester.pumpAndSettle();
    expect(find.text('Parada 2 de 3'), findsOneWidget);
    backend.osrm.clear();

    await _iniciarNavegacion(tester);
    expect(find.textContaining('2 paradas restantes'), findsOneWidget);
    expect(
      backend.osrm.map((Uri u) => u.path).join(' '),
      contains(_destinoParadaDos),
    );
  });

  testWidgets(
    'al reabrir la app continúa desde la siguiente parada pendiente',
    (tester) async {
      final db = memoryDatabase();
      addTearDown(db.close);
      final backend = _BackendConEstado();
      await _abrir(tester, backend, db);
      await _marcarPrimera(tester);

      // Cierra y reabre la app (mismo teléfono: misma base local).
      await tester.pumpWidget(const SizedBox());
      backend.osrm.clear();
      await _abrir(tester, backend, db);

      expect(find.text('Parada 2 de 3'), findsOneWidget);
      await _iniciarNavegacion(tester);
      expect(find.textContaining('2 paradas restantes'), findsOneWidget);
      expect(
        backend.osrm.map((Uri u) => u.path).join(' '),
        contains(_destinoParadaDos),
      );
    },
  );

  testWidgets('sin señal al reabrir usa la copia guardada y sigue en la 2', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final backend = _BackendConEstado();
    await _abrir(tester, backend, db);
    backend.sinRed = true;
    await _marcarPrimera(tester);

    await tester.pumpWidget(const SizedBox());
    backend.osrm.clear();
    await _abrir(tester, backend, db);

    expect(find.text('Parada 2 de 3'), findsOneWidget);
    await _iniciarNavegacion(tester);
    expect(find.textContaining('2 paradas restantes'), findsOneWidget);
  });
}
