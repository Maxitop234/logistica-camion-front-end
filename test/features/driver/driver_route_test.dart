import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/abrir_seccion.dart';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/features/driver/data/gps_location_source.dart';
import 'package:logistica_camion_front_end/features/driver/data/permiso_notificaciones.dart';
import 'package:logistica_camion_front_end/features/navegacion/presentation/capa_ruta_navegacion.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

/// Backend simulado del chofer. Con [sinRed] cada petición falla como si el
/// teléfono no tuviera señal.
class _Backend {
  _Backend({this.estado = 'planificada'});

  String estado;
  bool sinRed = false;

  /// Código con que responde `sincronizar-lote` (null = 200).
  int? codigoLote;

  /// Si no es null, el backend responde que el administrador canceló la ruta.
  Map<String, Object?>? cancelada;

  /// Ruta con que responde `iniciar` (null = sin cuerpo útil).
  Map<String, Object?>? respuestaIniciar;

  /// Cuerpo que la app envió a `iniciar` (null si no envió posición).
  Map<String, dynamic>? cuerpoIniciar;
  final RequestLog log = RequestLog();

  http.Client get client => MockClient((http.Request r) async {
    final ruta = r.url.path.replaceFirst('/api/v1', '');
    if (sinRed) {
      throw http.ClientException('Network is unreachable');
    }
    log.lines.add('${r.method} $ruta');
    if (r.body.isNotEmpty) {
      log.bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
    }
    if (ruta == '/chofer/ruta-activa') {
      if (cancelada != null) {
        return jsonResponse(<String, Object?>{
          'data': null,
          'cancelada': cancelada,
        });
      }
      if (estado == 'completada') {
        return jsonResponse(<String, Object?>{'data': null});
      }
      return jsonResponse(rutaActivaJson(estado: estado));
    }
    if (ruta.endsWith('/sincronizar-lote') && codigoLote != null) {
      return jsonResponse(<String, Object?>{
        'message': codigoLote == 401
            ? 'Unauthenticated.'
            : 'La ruta debe estar en curso para registrar recolecciones.',
      }, codigoLote!);
    }
    if (ruta == '/auth/login') {
      return loginOk('chofer');
    }
    if (ruta.endsWith('/iniciar')) {
      estado = 'en_curso';
      cuerpoIniciar = r.body.isEmpty
          ? null
          : jsonDecode(r.body) as Map<String, dynamic>;
      if (respuestaIniciar != null) {
        return jsonResponse(respuestaIniciar);
      }
    }
    if (ruta.endsWith('/finalizar')) {
      estado = 'completada';
    }
    return jsonResponse(<String, Object?>{'message': 'ok'});
  });
}

Future<void> _pumpChofer(
  WidgetTester tester,
  _Backend backend, {
  AppDatabase? database,
  GpsLocationSource? gps,
  PermisoNotificaciones? notificaciones,
}) {
  return pumpApp(
    tester,
    notificaciones: notificaciones,
    client: backend.client,
    database: database,
    gpsLocationSource: gps,
    prefs: <String, Object>{
      'auth_token': '1|abc',
      'auth_role': 'chofer',
      'auth_email': 'chofer@ecoruta.test',
    },
  );
}

class _NotificacionesRechazadas implements PermisoNotificaciones {
  int solicitudes = 0;

  @override
  Future<bool?> activas() async => false;

  @override
  Future<bool?> solicitar() async {
    solicitudes++;
    return false;
  }
}

/// La ruta como la devuelve `iniciar` con el chofer junto a la Universidad de
/// La Frontera: el servidor la pone primera y deja Los Pablos al final.
Map<String, Object?> _rutaOrdenadaDesdeLaUfro() {
  final json = rutaActivaJson(estado: 'en_curso');
  final data = json['data']! as Map<String, Object?>;
  const nuevoOrden = <int, int>{13: 1, 12: 2, 11: 3};
  for (final Object? parada in data['paradas']! as List<Object?>) {
    final p = parada! as Map<String, Object?>;
    p['orden_parada'] = nuevoOrden[(p['punto']! as Map<String, Object?>)['id']];
  }
  return json;
}

Future<void> _irA(WidgetTester tester, String seccion) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationRail),
      matching: find.text(seccion),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _marcarPrimera(WidgetTester tester, {String obs = ''}) async {
  final recolectado = find.widgetWithText(FilledButton, 'Recolectado').first;
  await tester.ensureVisible(recolectado);
  await tester.pumpAndSettle();
  await tester.tap(recolectado);
  await tester.pumpAndSettle();
  if (obs.isNotEmpty) {
    await tester.enterText(find.byType(TextField), obs);
  }
  await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra la ruta del día y su siguiente parada', (tester) async {
    await _pumpChofer(tester, _Backend());

    expect(find.text('Ruta del 18-11-2026'), findsOneWidget);
    expect(find.text('Parada 1 de 3'), findsOneWidget);
    expect(find.text('Siguiente parada'), findsOneWidget);
    expect(find.text('1. Condominio Los Pablos'), findsOneWidget);
    // Las secciones secundarias vienen cerradas y la leyenda del chofer solo
    // incluye Alto, Lleno y Medio (con su nota).
    expect(find.text('puntos excluidos'), findsNothing);
    expect(find.text('Todas las paradas'), findsOneWidget);
    expect(find.text('Vacío'), findsNothing);
    expect(find.text('Bajo'), findsNothing);
    expect(find.text('Medio: no incluido en la ruta de hoy'), findsOneWidget);
    await abrirSeccion(
      tester,
      'Detalles de la ruta',
      visible: 'puntos excluidos',
    );
    expect(find.text('9 de 12 puntos excluidos (75 %)'), findsOneWidget);
    expect(find.textContaining('Camión asignado: KJTR-21'), findsOneWidget);
    // Sin iniciar no se puede registrar ni hay transmisión GPS.
    expect(find.widgetWithText(FilledButton, 'Recolectado'), findsNothing);
    await abrirSeccion(tester, 'GPS y dispositivo', visible: 'GPS detenido');
    expect(find.text('GPS detenido'), findsOneWidget);
  });

  testWidgets('sin ruta asignada muestra el estado vacío', (tester) async {
    await pumpApp(
      tester,
      client: MockClient(
        (_) async => jsonResponse(<String, Object?>{'data': null}),
      ),
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      },
    );
    expect(
      find.text('No tienes rutas asignadas por el momento'),
      findsOneWidget,
    );
  });

  testWidgets('iniciar la ruta activa el registro y la transmisión GPS', (
    tester,
  ) async {
    final backend = _Backend();
    await _pumpChofer(tester, backend);

    await tester.ensureVisible(find.text('Iniciar ruta'));
    await tester.tap(find.text('Iniciar ruta'));
    await tester.pumpAndSettle();

    expect(backend.log.lines, contains('POST /rutas/7/iniciar'));
    // Sin lectura de GPS no envía posición: el servidor usa la última conocida.
    expect(backend.cuerpoIniciar, isNull);
    await abrirSeccion(tester, 'Más acciones', visible: 'Finalizar ruta');
    expect(find.text('Finalizar ruta'), findsOneWidget);
    await abrirSeccion(tester, 'GPS y dispositivo', visible: 'GPS activo');
    expect(find.textContaining('GPS activo'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Recolectado'), findsOneWidget);
  });

  testWidgets(
    'sin permiso de notificaciones explica dónde activarlo e inicia la ruta',
    (tester) async {
      final backend = _Backend();
      final notificaciones = _NotificacionesRechazadas();
      await _pumpChofer(tester, backend, notificaciones: notificaciones);

      await tester.ensureVisible(find.text('Iniciar ruta'));
      await tester.tap(find.text('Iniciar ruta'));
      // El botón sigue girando tras el diálogo: no se puede esperar al reposo.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Permitir'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(notificaciones.solicitudes, 1);
      expect(find.textContaining('Ajustes → Aplicaciones'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(backend.log.lines, contains('POST /rutas/7/iniciar'));
    },
  );

  testWidgets(
    'al iniciar envía la posición del chofer y sigue el orden que decide el servidor',
    (tester) async {
      final backend = _Backend()..respuestaIniciar = _rutaOrdenadaDesdeLaUfro();
      await _pumpChofer(
        tester,
        backend,
        gps: FakeGpsLocationSource(
          lecturaInicial: LecturaGps(
            latitud: -38.7475,
            longitud: -72.6165,
            velocidadKmh: 0,
            precisionM: 8,
            capturadoEn: DateTime.utc(2026, 11, 18, 12),
          ),
        ),
      );
      expect(find.text('1. Condominio Los Pablos'), findsOneWidget);

      await tester.ensureVisible(find.text('Iniciar ruta'));
      await tester.tap(find.text('Iniciar ruta'));
      await tester.pumpAndSettle();

      expect(backend.cuerpoIniciar, <String, Object?>{
        'latitud': -38.7475,
        'longitud': -72.6165,
      });
      expect(find.text('1. Universidad de La Frontera'), findsOneWidget);
      expect(find.text('1. Condominio Los Pablos'), findsNothing);
    },
  );

  testWidgets('registrar una recolección la envía en un lote idempotente', (
    tester,
  ) async {
    final backend = _Backend(estado: 'en_curso');
    await _pumpChofer(tester, backend);

    await _marcarPrimera(tester, obs: 'Tapa rota');

    expect(backend.log.lines, contains('POST /rutas/7/sincronizar-lote'));
    final lote =
        (backend.log.bodies.single['recolecciones'] as List<dynamic>).single
            as Map<String, dynamic>;
    expect(lote['punto_id'], 11);
    expect(lote['observaciones'], 'Tapa rota');
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(lote['sync_uuid'] as String),
      isTrue,
      reason: 'sync_uuid debe ser un UUID v4',
    );
    expect(find.text('Parada 2 de 3'), findsOneWidget);
    // La siguiente parada pasa a ser la 2.
    expect(
      find.text('2. Contenedor Feria Pinto · Sector Centro de Temuco'),
      findsOneWidget,
    );

    await _irA(tester, 'Recolección');
    expect(find.text('Todo sincronizado'), findsOneWidget);
    expect(find.textContaining('sincronizada'), findsOneWidget);
  });

  testWidgets('sin señal la recolección queda en la cola y se envía después', (
    tester,
  ) async {
    final backend = _Backend(estado: 'en_curso');
    await _pumpChofer(tester, backend);
    await _irA(tester, 'Recolección');

    backend.sinRed = true;
    await _marcarPrimera(tester);

    // La interfaz se actualiza aunque no haya red.
    expect(find.text('1 registro(s) por sincronizar'), findsOneWidget);
    expect(find.textContaining('por sincronizar ·'), findsNothing);
    expect(find.textContaining('· por sincronizar'), findsOneWidget);
    expect(
      find.text('Sin conexión. Se reintentará automáticamente.'),
      findsOneWidget,
    );

    backend.sinRed = false;
    await tester.tap(find.text('Sincronizar ahora'));
    await tester.pumpAndSettle();

    expect(backend.log.lines, contains('POST /rutas/7/sincronizar-lote'));
    expect(find.text('Todo sincronizado'), findsOneWidget);
    expect(find.textContaining('· sincronizada'), findsOneWidget);
  });

  testWidgets('sin señal al abrir usa la ruta guardada y conserva la cola', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final backend = _Backend(estado: 'en_curso');
    await _pumpChofer(tester, backend, database: db);
    backend.sinRed = true;
    await _marcarPrimera(tester);

    // Se cierra la app y se vuelve a abrir sin señal.
    await tester.pumpWidget(const SizedBox());
    await _pumpChofer(tester, backend, database: db);

    expect(
      find.text('Sin conexión: se muestra la ruta guardada en el teléfono.'),
      findsOneWidget,
    );
    expect(find.text('Parada 2 de 3'), findsOneWidget);
    expect((await db.recoleccionesPendientes()).single.puntoId, 11);
  });

  testWidgets('no finaliza la ruta si quedan recolecciones sin enviar', (
    tester,
  ) async {
    final backend = _Backend(estado: 'en_curso');
    await _pumpChofer(tester, backend);
    backend.sinRed = true;
    await _marcarPrimera(tester);
    // Deja que se cierre el aviso de la recolección (los avisos se encolan).
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await abrirSeccion(tester, 'Más acciones', visible: 'Finalizar ruta');
    await pulsarBoton(tester, 'Finalizar ruta');
    await tester.tap(find.widgetWithText(FilledButton, 'Finalizar'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Quedan recolecciones sin sincronizar'),
      findsOneWidget,
    );
    expect(backend.log.lines, isNot(contains('POST /rutas/7/finalizar')));

    backend.sinRed = false;
    await abrirSeccion(tester, 'Más acciones', visible: 'Finalizar ruta');
    await pulsarBoton(tester, 'Finalizar ruta');
    await tester.tap(find.widgetWithText(FilledButton, 'Finalizar'));
    await tester.pumpAndSettle();

    expect(backend.log.lines, contains('POST /rutas/7/finalizar'));
    // Finalizada, la pantalla pasa sola al estado sin ruta.
    expect(
      find.text('No tienes rutas asignadas por el momento'),
      findsOneWidget,
    );
  });

  testWidgets(
    'el polling detecta automáticamente una ruta asignada, muestra flechas, pantalla completa y GPS externo',
    (tester) async {
      var asignada = false;
      (double, double, String)? destinoGps;

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        if (ruta == '/chofer/ruta-activa') {
          if (!asignada) {
            return jsonResponse(<String, Object?>{'data': null});
          }
          final json = rutaActivaJson();
          final paradas =
              (json['data']! as Map<String, Object?>)['paradas']!
                  as List<Object?>;
          (paradas[1]! as Map<String, Object?>)
            ..['distancia_tramo_km'] = 3.4
            ..['duracion_tramo_min'] = 7;
          return jsonResponse(json);
        }
        return jsonResponse(<String, Object?>{'message': 'ok'});
      });

      await pumpApp(
        tester,
        client: client,
        size: const Size(1280, 900),
        intervaloPollingRuta: const Duration(seconds: 15),
        abrirGpsExterno: (double lat, double lng, String nombre) async {
          destinoGps = (lat, lng, nombre);
          return true;
        },
        prefs: <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'chofer',
          'auth_email': 'chofer@ecoruta.test',
        },
      );

      expect(
        find.text('No tienes rutas asignadas por el momento'),
        findsOneWidget,
      );

      // El administrador genera una ruta: tras el ciclo de 15 s aparece sola.
      asignada = true;
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();

      expect(find.text('Ruta del 18-11-2026'), findsOneWidget);
      expect(find.textContaining('3.4 km · ~7 min'), findsOneWidget);
      // Misma capa de ruta que la navegación (flechas continuas, tramo activo).
      expect(find.byType(CapaRutaNavegacion), findsOneWidget);

      // Botón "Abrir en GPS" sin costo de API.
      await tester.tap(find.text('Abrir en GPS'));
      await tester.pump();
      expect(destinoGps?.$3, 'Condominio Los Pablos');

      // Pantalla completa del mapa y salida.
      await tester.ensureVisible(find.byTooltip('Pantalla completa'));
      await tester.tap(find.byTooltip('Pantalla completa'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Salir de pantalla completa'), findsWidgets);

      await tester.tap(find.byTooltip('Salir de pantalla completa').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Pantalla completa'), findsOneWidget);
    },
  );

  testWidgets(
    'si el admin cancela la ruta el chofer ve el aviso y lo confirma',
    (tester) async {
      final backend = _Backend()
        ..cancelada = <String, Object?>{
          'id': 7,
          'motivo': 'Camión con falla',
          'cancelada_en': '2026-11-22T14:00:00Z',
        };
      await _pumpChofer(tester, backend);

      expect(find.text('Tu ruta fue cancelada'), findsOneWidget);
      expect(find.textContaining('Camión con falla'), findsOneWidget);

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(find.text('Tu ruta fue cancelada'), findsNothing);
      expect(
        find.text('No tienes rutas asignadas por el momento'),
        findsOneWidget,
      );
    },
  );

  testWidgets('un aviso de cancelación ya confirmado no vuelve a salir', (
    tester,
  ) async {
    final backend = _Backend()
      ..cancelada = <String, Object?>{'id': 7, 'motivo': 'Lluvia'};
    await pumpApp(
      tester,
      client: backend.client,
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
        'ruta_cancelada_vista': 7,
      },
    );

    expect(find.text('Tu ruta fue cancelada'), findsNothing);
  });

  testWidgets(
    'la ruta se cancela mientras se navega: se cierra con un mensaje',
    (tester) async {
      var cancelada = false;
      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        if (ruta == '/chofer/ruta-activa') {
          if (cancelada) {
            return jsonResponse(<String, Object?>{
              'data': null,
              'cancelada': <String, Object?>{
                'id': 7,
                'motivo': 'Lluvia fuerte',
              },
            });
          }
          return jsonResponse(rutaActivaJson(estado: 'en_curso'));
        }
        return jsonResponse(<String, Object?>{'message': 'ok'});
      });
      await pumpApp(
        tester,
        client: client,
        size: const Size(1280, 900),
        intervaloPollingRuta: const Duration(seconds: 15),
        prefs: <String, Object>{
          'auth_token': '1|abc',
          'auth_role': 'chofer',
          'auth_email': 'chofer@ecoruta.test',
        },
      );

      await tester.ensureVisible(find.text('Iniciar navegación'));
      await tester.tap(find.text('Iniciar navegación'));
      await tester.pumpAndSettle();
      expect(find.byType(CapaRutaNavegacion), findsWidgets);

      cancelada = true;
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('canceló tu ruta: Lluvia fuerte'),
        findsOneWidget,
      );
      expect(find.text('Tu ruta fue cancelada'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'una recolección rechazada se muestra con su motivo y se descarta',
    (tester) async {
      final backend = _Backend(estado: 'en_curso')..codigoLote = 422;
      await _pumpChofer(tester, backend);
      await _irA(tester, 'Recolección');
      await _marcarPrimera(tester);

      expect(find.textContaining('no se pudieron enviar'), findsOneWidget);
      expect(find.textContaining('La ruta debe estar en curso'), findsWidgets);
      // No se reintenta sola: un único envío.
      expect(
        backend.log.lines.where((l) => l.endsWith('sincronizar-lote')),
        hasLength(1),
      );
      // La parada vuelve a quedar pendiente (el servidor no la aceptó).
      expect(find.textContaining('· por sincronizar'), findsNothing);

      await tester.tap(find.text('Descartar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('no se pudieron enviar'), findsNothing);
    },
  );

  testWidgets('no finaliza con recolecciones rechazadas sin confirmar', (
    tester,
  ) async {
    final backend = _Backend(estado: 'en_curso')..codigoLote = 422;
    await _pumpChofer(tester, backend);
    await _irA(tester, 'Recolección');
    await _marcarPrimera(tester);
    // Se espera a que el aviso inferior no tape el botón.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await _irA(tester, 'Mi ruta');
    await abrirSeccion(tester, 'Más acciones', visible: 'Finalizar ruta');
    await tester.ensureVisible(find.text('Finalizar ruta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar ruta'));
    await tester.pumpAndSettle();

    expect(find.text('Hay recolecciones rechazadas'), findsOneWidget);
    await tester.tap(find.text('Resolverlas'));
    await tester.pumpAndSettle();
    expect(backend.log.lines.where((l) => l.endsWith('/finalizar')), isEmpty);
  });

  testWidgets('cerrar sesión con pendientes avisa y conserva la cola', (
    tester,
  ) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final backend = _Backend(estado: 'en_curso');
    await _pumpChofer(tester, backend, database: db);
    backend.sinRed = true;
    await _irA(tester, 'Recolección');
    await _marcarPrimera(tester);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Hay registros sin enviar'), findsOneWidget);

    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresar'), findsNothing);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresar'), findsOneWidget);
    expect(await db.recoleccionesPendientes(), hasLength(1));
  });

  testWidgets('token vencido (401): vuelve al login sin perder la cola y al '
      'entrar de nuevo se retoma la ruta', (tester) async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final backend = _Backend(estado: 'en_curso')..codigoLote = 401;
    await _pumpChofer(tester, backend, database: db);
    await _irA(tester, 'Recolección');
    await _marcarPrimera(tester);
    await tester.pumpAndSettle();

    expect(find.text('Ingresar'), findsOneWidget);
    expect(await db.recoleccionesPendientes(), hasLength(1));
    expect(await db.recoleccionesFallidas(), isEmpty);

    // Vuelve a iniciar sesión: la ruta sigue en curso y lo pendiente se envía.
    backend.codigoLote = null;
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Correo electrónico'),
      'chofer@ecoruta.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contraseña'),
      'secreto123',
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Ruta del 18-11-2026'), findsOneWidget);
    expect(await db.recoleccionesPendientes(), isEmpty);
  });
}
