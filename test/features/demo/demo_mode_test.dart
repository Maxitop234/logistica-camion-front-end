import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/config/app_config.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_map.dart';
import 'package:logistica_camion_front_end/features/driver/data/gps_location_source.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

void main() {
  testWidgets('ninguna vista muestra una franja de ambiente de demostración', (
    tester,
  ) async {
    final franja = find.textContaining('Ambiente de demostración');

    // 1. Pantalla de login.
    await pumpApp(
      tester,
      client: clientReturning((_) => jsonResponse(<String, Object?>{})),
    );
    expect(find.text('Ingresar'), findsOneWidget);
    expect(franja, findsNothing);

    // 2. Portal administrador.
    await pumpApp(
      tester,
      client: clientReturning(
        (_) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
      ),
      prefs: const <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'administrador',
        'auth_email': 'admin@demo.ecoruta.cl',
        'auth_nombre': 'Administración EcoRuta',
      },
    );
    expect(find.byTooltip('Configuración'), findsWidgets);
    expect(franja, findsNothing);

    // 3. Portal chofer.
    await pumpApp(
      tester,
      client: clientReturning(
        (_) => jsonResponse(<String, Object?>{'data': null}),
      ),
      prefs: const <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'nelson.ponce@demo.ecoruta.cl',
        'auth_nombre': 'Nelson Ponce',
      },
    );
    expect(find.byTooltip('Configuración'), findsWidgets);
    expect(franja, findsNothing);
  });

  for (final demo in <bool>[true, false]) {
    testWidgets('la marca de datos de ejemplo ${demo ? '' : 'no '}aparece', (
      tester,
    ) async {
      await pumpApp(
        tester,
        overrides: [modoDemoProvider.overrideWithValue(demo)],
        client: clientReturning(
          (_) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
        ),
        prefs: const <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'administrador',
          'auth_email': 'admin@ecoruta.test',
        },
      );

      expect(
        find.byTooltip('Datos de ejemplo'),
        demo ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets(
    'Ubicación de prueba en Configuración del chofer respeta estrictamente APP_DEMO_MODE',
    (tester) async {
      await pumpApp(
        tester,
        client: clientReturning(
          (_) => jsonResponse(<String, Object?>{'data': null}),
        ),
        prefs: const <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'chofer',
          'auth_email': 'nelson.ponce@demo.ecoruta.cl',
          'auth_nombre': 'Nelson Ponce',
        },
      );

      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();

      if (!AppConfig.demoMode) {
        expect(find.text('Ubicación de prueba'), findsNothing);
        expect(find.text('Usar GPS real'), findsNothing);
        expect(find.text('Elegir punto en el mapa'), findsNothing);
        return;
      }

      // En modo demostración se muestra la sección para chofer.
      expect(find.text('Ubicación de prueba'), findsOneWidget);
      expect(find.text('Usar GPS real'), findsOneWidget);
      expect(find.text('Elegir punto en el mapa'), findsOneWidget);
      expect(find.byType(EcoMap), findsNothing);

      // Cambiar a «Elegir punto en el mapa» muestra EcoMap y las coordenadas.
      final botonMapa = find.text('Elegir punto en el mapa');
      await tester.ensureVisible(botonMapa);
      await tester.pumpAndSettle();
      await tester.tap(botonMapa);
      await tester.pumpAndSettle();
      expect(find.byType(EcoMap), findsOneWidget);
      expect(find.textContaining('-38.73590, -72.59040'), findsOneWidget);

      // Simular selección de otro punto tocando el mapa (callback onMapTap).
      final mapa = tester.widget<EcoMap>(find.byType(EcoMap));
      mapa.onMapTap!(const GeoPunto(-38.748, -72.617));
      await tester.pumpAndSettle();
      expect(find.textContaining('-38.74800, -72.61700'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('demo_ubicacion_modo'), 'punto_mapa');
      expect(prefs.getDouble('demo_ubicacion_lat'), closeTo(-38.748, 0.0001));
      expect(prefs.getDouble('demo_ubicacion_lng'), closeTo(-72.617, 0.0001));
    },
  );

  testWidgets(
    'Ubicación de prueba no aparece en Configuración del administrador incluso en modo demo',
    (tester) async {
      await pumpApp(
        tester,
        client: clientReturning(
          (_) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
        ),
        prefs: const <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'administrador',
          'auth_email': 'admin@demo.ecoruta.cl',
          'auth_nombre': 'Administración EcoRuta',
        },
      );

      await tester.tap(find.byTooltip('Configuración'));
      await tester.pumpAndSettle();

      expect(find.text('Ubicación de prueba'), findsNothing);
    },
  );

  testWidgets(
    'con ubicación de prueba en mapa, LocationBroadcasterNotifier envía ping simulado solo en modo demo',
    (tester) async {
      final pingsEnviados = <Map<String, dynamic>>[];
      final fuenteSinSensor = FakeGpsLocationSource(
        permiso: EstadoPermisoGps.noDisponible,
      );

      await pumpApp(
        tester,
        gpsLocationSource: fuenteSinSensor,
        prefs: const <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'chofer',
          'auth_email': 'nelson.ponce@demo.ecoruta.cl',
          'auth_nombre': 'Nelson Ponce',
          'demo_ubicacion_modo': 'punto_mapa',
          'demo_ubicacion_lat': -38.748,
          'demo_ubicacion_lng': -72.617,
        },
        client: MockClient((http.Request r) async {
          final ruta = r.url.path.replaceFirst('/api/v1', '');
          if (r.method == 'POST' && ruta == '/gps/ping') {
            pingsEnviados.add(jsonDecode(r.body) as Map<String, dynamic>);
            return jsonResponse(<String, Object?>{
              'message': 'Telemetría GPS registrada.',
              'data': <String, Object?>{
                'aceptados': 1,
                'duplicados': 0,
                'rechazados': 0,
              },
            }, 201);
          }
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(rutaActivaJson(estado: 'en_curso'));
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      if (AppConfig.demoMode) {
        expect(pingsEnviados, isNotEmpty);
        final ultimo = pingsEnviados.last;
        expect(ultimo['simulado'], isTrue);
        expect(ultimo['latitud'], closeTo(-38.748, 0.0001));
        expect(ultimo['longitud'], closeTo(-72.617, 0.0001));
      } else {
        // En modo empresa se ignora cualquier preferencia de prueba y nunca se
        // envían pings simulados.
        expect(pingsEnviados, isEmpty);
      }
    },
  );
}
