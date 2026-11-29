import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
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
  testWidgets('una ruta pendiente pide activar el GPS y envía la posición', (
    tester,
  ) async {
    final pings = <Map<String, dynamic>>[];
    var estado = 'pendiente_ubicacion';
    final gps = FakeGpsLocationSource(
      permiso: EstadoPermisoGps.denegado,
      lecturaInicial: LecturaGps(
        latitud: -38.738,
        longitud: -72.592,
        velocidadKmh: 0,
        precisionM: 9,
        capturadoEn: DateTime.utc(2026, 11, 28, 10),
      ),
    );

    await pumpApp(
      tester,
      prefs: _prefsChofer,
      gpsLocationSource: gps,
      client: clientReturning((http.Request r) {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(rutaActivaJson(estado: estado));
        }
        if (r.method == 'POST' && ruta == '/gps/ping') {
          pings.add(jsonDecode(r.body) as Map<String, dynamic>);
          estado = 'planificada';
          return jsonResponse(<String, Object?>{'data': <String, Object?>{}});
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
    );

    expect(find.text('Activa tu GPS para ordenar tu ruta'), findsOneWidget);
    expect(find.textContaining('Puntos reservados (3)'), findsOneWidget);
    expect(
      find.textContaining('se calculará con tu ubicación GPS'),
      findsOneWidget,
    );
    expect(find.text('Iniciar ruta'), findsNothing);
    // Sin permiso no se envía nada por su cuenta.
    expect(pings, isEmpty);

    gps.permiso = EstadoPermisoGps.permitido;
    await tester.tap(find.text('Activar GPS'));
    await tester.pumpAndSettle();

    expect(pings.single['ruta_id'], 7);
    expect(find.text('Activa tu GPS para ordenar tu ruta'), findsNothing);
    await tester.ensureVisible(find.text('Iniciar ruta'));
    expect(find.text('Iniciar ruta'), findsOneWidget);
  });

  testWidgets('una ruta automática espera el GPS y se refresca sola al quedar '
      'planificada', (tester) async {
    var estado = 'pendiente_ubicacion';
    await pumpApp(
      tester,
      prefs: _prefsChofer,
      gpsLocationSource: FakeGpsLocationSource(
        permiso: EstadoPermisoGps.denegado,
      ),
      intervaloPollingRuta: const Duration(seconds: 15),
      client: clientReturning((http.Request r) {
        if (r.url.path.endsWith('/chofer/ruta-activa')) {
          return jsonResponse(
            rutaActivaJson(
              estado: estado,
              sinParadas: estado == 'pendiente_ubicacion',
            ),
          );
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
    );

    expect(
      find.text('Tu ruta se armará cuando actives el GPS'),
      findsOneWidget,
    );
    expect(find.text('Activar GPS'), findsOneWidget);
    expect(find.textContaining('Puntos reservados'), findsNothing);

    estado = 'planificada';
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();

    expect(find.text('Tu ruta se armará cuando actives el GPS'), findsNothing);
    await tester.ensureVisible(find.text('Todas las paradas'));
    await tester.tap(find.text('Todas las paradas'));
    await tester.pumpAndSettle();
    // En la siguiente parada y en la lista desplegada.
    expect(find.text('1. Condominio Los Pablos'), findsNWidgets(2));
  });
}
