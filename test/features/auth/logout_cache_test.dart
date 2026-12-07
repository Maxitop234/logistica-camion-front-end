import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/auth/application/auth_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../support/pump_app.dart';
import '../../support/sesion_prueba.dart';

void main() {
  test('cerrar sesión borra la ruta guardada y conserva la cola', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auth_token': '1|abc',
      'auth_role': 'chofer',
      'auth_email': 'a@ecoruta.test',
    });
    final prefs = await SharedPreferences.getInstance();
    final db = memoryDatabase();
    addTearDown(db.close);
    await db.guardarRuta(
      rutaId: 7,
      fechaProgramada: '2026-11-22',
      payload: '{}',
    );
    await db.encolarRecoleccion(
      PendingCollectionsOutboxCompanion.insert(
        syncUuid: 'u1',
        rutaId: 7,
        puntoId: 1,
        collectedAt: DateTime(2026, 11, 22),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        almacenSesionProvider.overrideWithValue(await sesionDePrueba(prefs)),
        appDatabaseProvider.overrideWithValue(db),
        httpClientProvider.overrideWithValue(
          MockClient((http.Request _) async => http.Response('{}', 200)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).logout();

    expect(await db.rutaGuardada(), isNull);
    expect(await db.recoleccionesPendientes(), hasLength(1));
  });
}
