import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';

import '../support/pump_app.dart';

PendingCollectionsOutboxCompanion _fila(String uuid, {int puntoId = 11}) =>
    PendingCollectionsOutboxCompanion.insert(
      syncUuid: uuid,
      rutaId: 7,
      puntoId: puntoId,
      collectedAt: DateTime(2026, 11, 18, 9, 30),
      observaciones: const Value<String?>('Contenedor con tapa rota'),
    );

void main() {
  late AppDatabase db;

  setUp(() => db = memoryDatabase());
  tearDown(() => db.close());

  test('la cola guarda cada recolección una sola vez por sync_uuid', () async {
    await db.encolarRecoleccion(_fila('a'));
    await db.encolarRecoleccion(_fila('a'));
    await db.encolarRecoleccion(_fila('b', puntoId: 12));

    final pendientes = await db.recoleccionesPendientes();
    expect(pendientes.map((PendingCollection p) => p.syncUuid), <String>[
      'a',
      'b',
    ]);
    expect(pendientes.first.observaciones, 'Contenedor con tapa rota');
    expect(pendientes.first.intentos, 0);
  });

  test('registra fallos y quita las recolecciones confirmadas', () async {
    await db.encolarRecoleccion(_fila('a'));
    await db.encolarRecoleccion(_fila('b', puntoId: 12));

    await db.registrarFallo(<String>['a', 'b'], 'Sin conexión');
    await db.registrarFallo(<String>['a'], 'Sin conexión');
    final conFallos = await db.recoleccionesPendientes();
    expect(conFallos.map((PendingCollection p) => p.intentos), <int>[2, 1]);
    expect(conFallos.first.ultimoError, 'Sin conexión');

    await db.quitarRecolecciones(<String>['a']);
    final restantes = await db.recoleccionesPendientes();
    expect(restantes.single.syncUuid, 'b');
  });

  test('guarda solo la última ruta del día', () async {
    await db.guardarRuta(
      rutaId: 1,
      fechaProgramada: '2026-11-17',
      payload: '{}',
    );
    await db.guardarRuta(
      rutaId: 2,
      fechaProgramada: '2026-11-18',
      payload: '{"id":2}',
    );
    await db.guardarRuta(
      rutaId: 2,
      fechaProgramada: '2026-11-18',
      payload: '{"id":2,"x":1}',
    );

    final guardada = await db.rutaGuardada();
    expect(guardada!.rutaId, 2);
    expect(guardada.payload, '{"id":2,"x":1}');
    expect(await db.select(db.cachedRoutes).get(), hasLength(1));
  });
}
