import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/auth/application/auth_notifier.dart';
import 'package:logistica_camion_front_end/features/auth/data/almacen_sesion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

/// Almacén que falla en todo, como un Keystore dañado.
class _AlmacenRoto implements AlmacenSeguro {
  @override
  Future<String?> leer(String clave) async => throw StateError('roto');
  @override
  Future<void> escribir(String clave, String valor) async =>
      throw StateError('roto');
  @override
  Future<void> borrar(String clave) async => throw StateError('roto');
}

Future<SharedPreferences> _prefs(Map<String, Object> valores) async {
  SharedPreferences.setMockInitialValues(valores);
  return SharedPreferences.getInstance();
}

void main() {
  test('guarda y lee el token; no toca SharedPreferences', () async {
    final prefs = await _prefs({});
    final almacen = AlmacenSeguroMemoria();
    final sesion = await AlmacenSesion.cargar(almacen: almacen, prefs: prefs);
    expect(sesion.token, isNull);

    await sesion.guardarToken('7|xyz');

    expect(sesion.token, '7|xyz');
    expect(almacen.datos[claveTokenSeguro], '7|xyz');
    expect(prefs.containsKey(claveTokenAntigua), isFalse);
    final reabierta = await AlmacenSesion.cargar(
      almacen: almacen,
      prefs: prefs,
    );
    expect(reabierta.token, '7|xyz');
  });

  test('migra el token de SharedPreferences y lo borra de ahí', () async {
    final prefs = await _prefs({'auth_token': '1|viejo'});
    final almacen = AlmacenSeguroMemoria();

    final sesion = await AlmacenSesion.cargar(almacen: almacen, prefs: prefs);

    expect(sesion.token, '1|viejo');
    expect(almacen.datos[claveTokenSeguro], '1|viejo');
    expect(prefs.getString(claveTokenAntigua), isNull);
  });

  test('si ya hay token seguro, descarta el antiguo sobrante', () async {
    final prefs = await _prefs({'auth_token': '1|viejo'});
    final almacen = AlmacenSeguroMemoria({claveTokenSeguro: '2|nuevo'});

    final sesion = await AlmacenSesion.cargar(almacen: almacen, prefs: prefs);

    expect(sesion.token, '2|nuevo');
    expect(prefs.getString(claveTokenAntigua), isNull);
  });

  test(
    'si el almacén seguro falla, conserva la sesión y el original',
    () async {
      final prefs = await _prefs({'auth_token': '1|viejo'});

      final sesion = await AlmacenSesion.cargar(
        almacen: _AlmacenRoto(),
        prefs: prefs,
      );

      expect(sesion.token, '1|viejo');
      expect(prefs.getString(claveTokenAntigua), '1|viejo');
      await sesion.guardarToken('3|otro');
      expect(sesion.token, '3|otro');
    },
  );

  test('cerrar sesión borra el token del almacén seguro', () async {
    final prefs = await _prefs({
      'auth_role': 'chofer',
      'auth_email': 'a@ecoruta.test',
    });
    final almacen = AlmacenSeguroMemoria({claveTokenSeguro: '1|abc'});
    final db = memoryDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        almacenSesionProvider.overrideWithValue(
          await AlmacenSesion.cargar(almacen: almacen, prefs: prefs),
        ),
        appDatabaseProvider.overrideWithValue(db),
        httpClientProvider.overrideWithValue(
          MockClient((http.Request _) async => http.Response('{}', 200)),
        ),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(authProvider)?.token, '1|abc');

    await container.read(authProvider.notifier).logout();

    expect(almacen.datos, isEmpty);
    expect(container.read(almacenSesionProvider).token, isNull);
    expect(container.read(authProvider), isNull);
  });

  test('una sesión vencida (401) también borra el token', () async {
    final prefs = await _prefs({
      'auth_role': 'administrador',
      'auth_email': 'a@ecoruta.test',
    });
    final almacen = AlmacenSeguroMemoria({claveTokenSeguro: '1|abc'});
    final db = memoryDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        almacenSesionProvider.overrideWithValue(
          await AlmacenSesion.cargar(almacen: almacen, prefs: prefs),
        ),
        appDatabaseProvider.overrideWithValue(db),
        httpClientProvider.overrideWithValue(
          MockClient((http.Request _) async => http.Response('{}', 401)),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(authProvider);

    await container.read(authProvider.notifier).logout(vencida: true);

    expect(almacen.datos, isEmpty);
    expect(container.read(sesionVencidaProvider), isTrue);
  });
}
