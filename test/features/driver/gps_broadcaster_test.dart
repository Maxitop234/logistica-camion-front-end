import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/abrir_seccion.dart';

import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/features/driver/application/location_broadcaster_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/data/gps_location_source.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

const Map<String, Object> _prefsChofer = <String, Object>{
  'auth_token': '1|chofer',
  'auth_role': 'chofer',
  'auth_email': 'chofer@ecoruta.test',
  'auth_nombre': 'Pedro Soto',
};

void main() {
  testWidgets(
    'transmite pings GPS reales mientras la ruta está en curso y no muestra simulador en modo empresa',
    (tester) async {
      final pingsEnviados = <Map<String, dynamic>>[];
      final fakeGps = FakeGpsLocationSource(
        lecturaInicial: LecturaGps(
          latitud: -38.738,
          longitud: -72.592,
          velocidadKmh: 28.8,
          precisionM: 9.0,
          capturadoEn: DateTime.utc(2026, 11, 21, 10, 0),
        ),
      );

      await pumpApp(
        tester,
        size: const Size(1200, 1400),
        prefs: _prefsChofer,
        gpsLocationSource: fakeGps,
        client: clientReturning((http.Request r) {
          final ruta = r.url.path.replaceFirst('/api/v1', '');
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(rutaActivaJson(estado: 'en_curso'));
          }
          if (r.method == 'POST' && ruta == '/gps/ping') {
            pingsEnviados.add(jsonDecode(r.body) as Map<String, dynamic>);
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{'aceptados': 1},
            }, 201);
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      expect(pingsEnviados, hasLength(1));
      expect(pingsEnviados.single['ruta_id'], 7);
      expect(pingsEnviados.single['velocidad_kmh'], 28.8);
      expect(pingsEnviados.single['simulado'], isNull);
      await abrirSeccion(tester, 'GPS y dispositivo', visible: 'GPS activo');
      expect(find.textContaining('GPS activo'), findsWidgets);
      expect(find.text('1 envíos'), findsNothing);
      expect(find.textContaining('1 envíos'), findsOneWidget);
      // En modo empresa (APP_DEMO_MODE=false) nunca existe botón simulador.
      await abrirSeccion(
        tester,
        'GPS y dispositivo',
        visible: 'Simular avance',
      );
      expect(find.text('Simular avance GPS (Demo)'), findsNothing);
    },
  );

  testWidgets(
    'maneja permiso GPS denegado sin romper la app y permite reintentar',
    (tester) async {
      final fakeGps = FakeGpsLocationSource(
        permiso: EstadoPermisoGps.denegado,
        lecturaInicial: LecturaGps(
          latitud: -38.736,
          longitud: -72.591,
          velocidadKmh: 18.0,
          precisionM: 12.0,
          capturadoEn: DateTime.utc(2026, 11, 21, 10, 5),
        ),
      );
      var envios = 0;

      await pumpApp(
        tester,
        size: const Size(1200, 1400),
        prefs: _prefsChofer,
        gpsLocationSource: fakeGps,
        client: clientReturning((http.Request r) {
          final ruta = r.url.path.replaceFirst('/api/v1', '');
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(rutaActivaJson(estado: 'en_curso'));
          }
          if (r.method == 'POST' && ruta == '/gps/ping') {
            envios++;
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{'aceptados': 1},
            }, 201);
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      await abrirSeccion(
        tester,
        'GPS y dispositivo',
        visible: 'Reintentar GPS',
      );
      expect(find.text('Permiso de ubicación requerido'), findsOneWidget);
      expect(find.text('Reintentar GPS'), findsOneWidget);
      expect(find.text('Abrir ajustes'), findsOneWidget);
      expect(envios, 0);

      // El chofer concede el permiso y toca Reintentar GPS.
      fakeGps.permiso = EstadoPermisoGps.permitido;
      await tester.ensureVisible(find.text('Reintentar GPS'));
      await tester.tap(find.text('Reintentar GPS'));
      await tester.pumpAndSettle();

      expect(envios, 1);
      await abrirSeccion(tester, 'GPS y dispositivo', visible: 'GPS activo');
      expect(find.textContaining('GPS activo'), findsWidgets);
    },
  );

  testWidgets(
    'encola pings ante corte de señal y los vacía antes de finalizar la ruta',
    (tester) async {
      final ordenPeticiones = <String>[];
      var sinSenalGps = true;
      final controller = StreamController<LecturaGps>();
      addTearDown(controller.close);

      final fakeGps = FakeGpsLocationSource(
        lecturaInicial: LecturaGps(
          latitud: -38.739,
          longitud: -72.594,
          velocidadKmh: 24.0,
          precisionM: 10.0,
          capturadoEn: DateTime.utc(2026, 11, 21, 10, 10),
        ),
        stream: controller.stream,
      );

      await pumpApp(
        tester,
        size: const Size(1200, 1400),
        prefs: _prefsChofer,
        gpsLocationSource: fakeGps,
        client: clientReturning((http.Request r) {
          final ruta = r.url.path.replaceFirst('/api/v1', '');
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(
              ordenPeticiones.contains('POST /rutas/7/finalizar')
                  ? <String, Object?>{'data': null}
                  : rutaActivaJson(estado: 'en_curso'),
            );
          }
          if (r.method == 'POST' && ruta == '/gps/ping') {
            if (sinSenalGps) {
              throw http.ClientException('Sin señal');
            }
            ordenPeticiones.add('POST /gps/ping');
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{'aceptados': 1},
            }, 201);
          }
          if (r.method == 'POST' && ruta == '/rutas/7/finalizar') {
            ordenPeticiones.add('POST /rutas/7/finalizar');
            return jsonResponse(rutaActivaJson(estado: 'completada'));
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      // El primer ping falló por corte de señal y quedó en cola.
      await abrirSeccion(
        tester,
        'GPS y dispositivo',
        visible: 'Reintentar envío',
      );
      expect(find.text('1 en cola'), findsOneWidget);
      expect(find.text('Reintentar envío GPS'), findsOneWidget);

      // Vuelve la señal y el chofer finaliza la ruta: la cola GPS se vacía ANTES de finalizar.
      sinSenalGps = false;
      await abrirSeccion(tester, 'Más acciones', visible: 'Finalizar ruta');
      await tester.ensureVisible(find.text('Finalizar ruta'));
      await tester.tap(find.text('Finalizar ruta'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Finalizar'));
      await tester.pumpAndSettle();

      expect(ordenPeticiones, <String>[
        'POST /gps/ping',
        'POST /rutas/7/finalizar',
      ]);
      // Tras finalizar la ruta, la transmisión GPS queda detenida y la
      // pantalla pasa al estado sin ruta.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      expect(container.read(locationBroadcasterProvider), isNull);
      expect(
        find.text('No tienes rutas asignadas por el momento'),
        findsOneWidget,
      );
    },
  );

  testWidgets('envía al reabrir las posiciones que quedaron guardadas', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await db.guardarPing(
      PendingPingsCompanion.insert(
        pingUuid: 'guardado-1',
        userId: 1,
        capturadoEn: DateTime.utc(2026, 11, 21, 9),
        payload: jsonEncode(<String, Object?>{
          'ping_uuid': 'guardado-1',
          'ruta_id': 7,
          'latitud': -38.73,
          'longitud': -72.6,
          'velocidad_kmh': 20,
          'capturado_en': '2026-11-21T09:00:00.000Z',
        }),
      ),
    );
    final enviados = <String>[];

    await pumpApp(
      tester,
      database: db,
      prefs: <String, Object>{..._prefsChofer, 'auth_user_id': 1},
      client: clientReturning((http.Request r) {
        if (r.url.path.endsWith('/gps/ping')) {
          enviados.add((jsonDecode(r.body) as Map)['ping_uuid'] as String);
        }
        return jsonResponse(<String, Object?>{'data': null});
      }),
    );
    await tester.pumpAndSettle();

    expect(enviados, <String>['guardado-1']);
    expect(await db.pingsPendientes(1), isEmpty);
  });
}
