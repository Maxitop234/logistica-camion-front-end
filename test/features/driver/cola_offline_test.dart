import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/auth/application/auth_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/application/sync_outbox_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';
import '../../support/sesion_prueba.dart';

/// Servidor falso: responde [respuesta] a `sincronizar-lote` y registra el
/// token con que llegó cada envío.
class _Servidor {
  http.Response Function(http.Request) respuesta = (_) =>
      http.Response('{"data":{}}', 200);
  final List<String> tokens = <String>[];
  int envios = 0;
  final List<Object?> cargas = <Object?>[];

  http.Client get client => MockClient((http.Request r) async {
    final ruta = r.url.path.replaceFirst('/api/v1', '');
    if (ruta == '/chofer/cargas-combustible') {
      final respuestaCarga = respuesta(r);
      if (respuestaCarga.statusCode < 300) {
        cargas.add(jsonDecode(r.body));
      }
      return respuestaCarga;
    }
    if (ruta.endsWith('/sincronizar-lote')) {
      envios++;
      tokens.add(r.headers['Authorization'] ?? '');
      return respuesta(r);
    }
    if (ruta == '/auth/login') {
      final correo =
          (jsonDecode(r.body) as Map<String, dynamic>)['email'] as String;
      return loginOk('chofer', id: correo.startsWith('otro') ? 2 : 1);
    }
    return http.Response('{}', 200);
  });
}

class _Entorno {
  _Entorno(this.container, this.db, this.servidor);

  final ProviderContainer container;
  final AppDatabase db;
  final _Servidor servidor;

  SyncOutboxService get cola => container.read(syncOutboxProvider.notifier);
  SyncState get estado => container.read(syncOutboxProvider);
}

Future<_Entorno> _entorno({int? userId = 1, String token = '1|abc'}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    'auth_token': token,
    'auth_role': 'chofer',
    'auth_email': 'chofer@ecoruta.test',
    'auth_user_id': ?userId,
  });
  final prefs = await SharedPreferences.getInstance();
  final db = memoryDatabase();
  final servidor = _Servidor();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      almacenSesionProvider.overrideWithValue(await sesionDePrueba(prefs)),
      appDatabaseProvider.overrideWithValue(db),
      httpClientProvider.overrideWithValue(servidor.client),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  // Instancia el servicio y deja terminar su carga inicial.
  container.read(syncOutboxProvider);
  await Future<void>.delayed(Duration.zero);
  return _Entorno(container, db, servidor);
}

Future<void> _fila(
  AppDatabase db,
  String uuid, {
  int userId = 1,
  int rutaId = 7,
  int puntoId = 11,
}) => db.encolarRecoleccion(
  PendingCollectionsOutboxCompanion.insert(
    syncUuid: uuid,
    rutaId: rutaId,
    puntoId: puntoId,
    collectedAt: DateTime(2026, 11, 22, 10),
    userId: Value<int>(userId),
  ),
);

http.Response _error(int codigo, String mensaje) =>
    http.Response(jsonEncode(<String, Object?>{'message': mensaje}), codigo);

void main() {
  test(
    'la carga de combustible usa la cola offline y se envía una vez',
    () async {
      final e = await _entorno();
      e.servidor.respuesta = (_) => throw http.ClientException('sin señal');

      final uuid = await e.cola.encolarCombustible(
        tipo: 'diesel',
        precioLitro: 1250,
        monto: 50000,
        cargadaEn: DateTime.utc(2026, 11, 20, 15),
      );
      await e.cola.sincronizar();
      expect(e.estado.pendientes, 1);
      expect(e.servidor.cargas, isEmpty);

      e.servidor.respuesta = (_) => http.Response('{"data":{}}', 201);
      await e.cola.sincronizar();

      expect(e.estado.pendientes, 0);
      expect(e.servidor.cargas.single, <String, Object?>{
        'sync_uuid': uuid,
        'tipo': 'diesel',
        'precio_litro': 1250,
        'monto': 50000,
        'cargada_en': '2026-11-20T15:00:00.000Z',
      });
    },
  );

  group('errores 4xx no reintentables', () {
    for (final (int codigo, String texto) in <(int, String)>[
      (403, 'no corresponde a tu cuenta'),
      (404, 'ya no existe'),
      (409, 'cambió de estado'),
      (422, 'La ruta debe estar en curso'),
    ]) {
      test('$codigo pasa a fallidas, con mensaje, y no se reintenta', () async {
        final e = await _entorno();
        e.servidor.respuesta = (_) =>
            _error(codigo, 'La ruta debe estar en curso para registrar.');
        await _fila(e.db, 'a');

        expect(await e.cola.sincronizar(), isTrue);

        expect(e.estado.pendientes, 0);
        expect(e.estado.fallidas, hasLength(1));
        expect(e.estado.fallidas.single.ultimoError, contains(texto));
        expect(e.estado.fallidas.single.codigoError, codigo);

        // Ni el envío manual ni el automático la vuelven a enviar.
        await e.cola.sincronizar();
        await e.cola.sincronizar(forzar: false);
        expect(e.servidor.envios, 1);
      });
    }

    test('descartar la quita y reintentar la devuelve a la cola', () async {
      final e = await _entorno();
      e.servidor.respuesta = (_) => _error(409, 'x');
      await _fila(e.db, 'a');
      await _fila(e.db, 'b', puntoId: 12);
      await e.cola.sincronizar();
      expect(e.estado.fallidas, hasLength(2));

      await e.cola.descartar('a');
      expect(e.estado.fallidas.single.syncUuid, 'b');

      e.servidor.respuesta = (_) => http.Response('{"data":{}}', 200);
      await e.cola.reintentarFallida('b');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(e.estado.fallidas, isEmpty);
      expect(e.estado.pendientes, 0);
      expect(await e.db.recoleccionesPendientes(), isEmpty);
    });

    test('cuenta desactivada: se conserva, no se marca fallida', () async {
      final e = await _entorno();
      e.servidor.respuesta = (_) => _error(403, 'La cuenta está desactivada.');
      await _fila(e.db, 'a');

      expect(await e.cola.sincronizar(), isFalse);

      expect(e.estado.pendientes, 1);
      expect(e.estado.fallidas, isEmpty);
    });
  });

  group('errores reintentables', () {
    test('la espera crece al doble y tiene tope', () {
      expect(esperaReintento(1), const Duration(seconds: 30));
      expect(esperaReintento(2), const Duration(seconds: 60));
      expect(esperaReintento(3), const Duration(seconds: 120));
      expect(esperaReintento(20), esperaMaximaSync);
      expect(esErrorReintentable(null), isTrue);
      expect(esErrorReintentable(503), isTrue);
      expect(esErrorReintentable(429), isTrue);
      expect(esErrorReintentable(422), isFalse);
      expect(esErrorReintentable(403), isFalse);
    });

    test('sin red queda pendiente y el automático respeta la espera', () async {
      final e = await _entorno();
      e.servidor.respuesta = (_) => throw http.ClientException('sin red');
      await _fila(e.db, 'a');

      expect(await e.cola.sincronizar(), isFalse);
      expect(e.estado.pendientes, 1);
      expect(e.estado.fallidas, isEmpty);
      final fila = (await e.db.recoleccionesPendientes()).single;
      expect(fila.intentos, 1);
      expect(fila.proximoIntento, isNotNull);

      // El temporizador (sin forzar) no reintenta antes de la hora.
      await e.cola.sincronizar(forzar: false);
      expect(e.servidor.envios, 1);

      // "Sincronizar ahora" sí lo intenta de inmediato.
      await e.cola.sincronizar();
      expect(e.servidor.envios, 2);

      // Vuelve la señal: se envía y se vacía.
      e.servidor.respuesta = (_) => http.Response('{"data":{}}', 200);
      expect(await e.cola.sincronizar(), isTrue);
      expect(await e.db.recoleccionesPendientes(), isEmpty);
    });

    test('5xx se reintenta y tras el máximo pasa a fallidas', () async {
      final e = await _entorno();
      e.servidor.respuesta = (_) => _error(503, 'Servicio no disponible');
      await _fila(e.db, 'a');

      for (var i = 0; i < maxIntentosServidor - 1; i++) {
        await e.cola.sincronizar();
        expect(e.estado.fallidas, isEmpty, reason: 'intento ${i + 1}');
        expect(e.estado.pendientes, 1);
      }
      await e.cola.sincronizar();

      expect(e.estado.pendientes, 0);
      expect(e.estado.fallidas.single.ultimoError, contains('varios intentos'));
      expect(e.servidor.envios, maxIntentosServidor);
    });
  });

  group('cola por usuario', () {
    test('nunca se envía con el token de otro usuario', () async {
      final e = await _entorno(userId: 2, token: '2|otro');
      await _fila(e.db, 'de-uno', userId: 1);

      await e.cola.sincronizar();

      expect(e.servidor.envios, 0);
      expect(e.estado.pendientes, 0);
      expect(e.estado.retenidas, 1);
      expect(await e.db.recoleccionesPendientes(userId: 1), hasLength(1));
    });

    test(
      'cambia el usuario: la cola anterior espera hasta que vuelva',
      () async {
        final e = await _entorno();
        await _fila(e.db, 'de-uno', userId: 1);
        e.servidor.respuesta = (_) => throw http.ClientException('sin red');
        await e.cola.sincronizar();
        expect(e.estado.pendientes, 1);
        final enviosAntes = e.servidor.envios;

        // El chofer 1 cierra sesión y entra el chofer 2 en el mismo teléfono.
        await e.container.read(authProvider.notifier).logout();
        await e.container
            .read(authProvider.notifier)
            .login(email: 'otro@ecoruta.test', password: 'x', deviceName: 't');
        e.container.read(syncOutboxProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(e.estado.pendientes, 0);
        expect(e.estado.retenidas, 1);
        e.servidor.respuesta = (_) => http.Response('{"data":{}}', 200);
        await e.cola.sincronizar();
        expect(e.servidor.envios, enviosAntes);

        // Vuelve el chofer 1: lo suyo se envía con su propio token.
        await e.container.read(authProvider.notifier).logout();
        await e.container
            .read(authProvider.notifier)
            .login(email: 'uno@ecoruta.test', password: 'x', deviceName: 't');
        e.container.read(syncOutboxProvider);
        await Future<void>.delayed(const Duration(milliseconds: 100));

        expect(e.servidor.envios, greaterThan(enviosAntes));
        expect(await e.db.recoleccionesPendientes(), isEmpty);
      },
    );

    test(
      'las filas antiguas sin dueño las adopta quien inicia sesión',
      () async {
        final e = await _entorno();
        await e.db.encolarRecoleccion(
          PendingCollectionsOutboxCompanion.insert(
            syncUuid: 'vieja',
            rutaId: 7,
            puntoId: 11,
            collectedAt: DateTime(2026, 11, 22),
          ),
        );

        await e.cola.sincronizar();

        expect(e.servidor.envios, 1);
        expect(await e.db.recoleccionesPendientes(), isEmpty);
      },
    );
  });

  group('sesión', () {
    test(
      '401 conserva la cola, no marca fallidas y cierra la sesión',
      () async {
        final e = await _entorno();
        e.servidor.respuesta = (_) => _error(401, 'Unauthenticated.');
        await _fila(e.db, 'a');
        await _fila(e.db, 'b', rutaId: 8);

        await e.cola.sincronizar();
        await Future<void>.delayed(const Duration(milliseconds: 100));

        // Se detiene en el primer 401 y la sesión local se limpia.
        expect(e.servidor.envios, 1);
        expect(e.container.read(authProvider), isNull);
        expect(await e.db.recoleccionesPendientes(), hasLength(2));
        expect(await e.db.recoleccionesFallidas(), isEmpty);
      },
    );

    test('la sesión sin id guardado lo completa con /auth/me', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'auth_token': '9|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          almacenSesionProvider.overrideWithValue(await sesionDePrueba(prefs)),
          httpClientProvider.overrideWithValue(
            MockClient((http.Request r) async {
              expect(r.url.path, endsWith('/auth/me'));
              return http.Response(
                jsonEncode(<String, Object?>{
                  'data': <String, Object?>{'id': 42},
                }),
                200,
              );
            }),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(authProvider)?.userId, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(container.read(authProvider)?.userId, 42);
      expect(prefs.getInt('auth_user_id'), 42);
    });
  });
}
