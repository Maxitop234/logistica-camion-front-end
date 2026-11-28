import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

/// Ruta del día guardada al abrir la jornada, para trabajar sin señal.
/// [payload] es el JSON de la ruta tal como lo devolvió el backend (con los
/// cambios locales ya aplicados).
class CachedRoutes extends Table {
  IntColumn get rutaId => integer()();
  TextColumn get fechaProgramada => text()();
  TextColumn get payload => text()();
  DateTimeColumn get guardadaEn => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{rutaId};
}

/// Cola de salida (outbox) con cada recolección marcada por el chofer y aún
/// no confirmada por el backend.
@DataClassName('PendingCollection')
class PendingCollectionsOutbox extends Table {
  @override
  String get tableName => 'pending_collections';

  /// UUID v4 generado en el teléfono: clave de idempotencia en el backend.
  TextColumn get syncUuid => text()();
  IntColumn get rutaId => integer()();
  IntColumn get puntoId => integer()();
  DateTimeColumn get collectedAt => dateTime()();
  TextColumn get observaciones => text().nullable()();
  IntColumn get intentos => integer().withDefault(const Constant(0))();
  TextColumn get ultimoError => text().nullable()();

  /// Usuario que marcó la recolección. Solo se envía con el token de ese
  /// usuario; 0 = fila anterior a este campo (la adopta quien inicie sesión).
  IntColumn get userId => integer().withDefault(const Constant(0))();

  /// `pendiente` (se reintenta) o `fallida` (rechazada de forma permanente
  /// por el servidor; espera que el chofer la reintente o la descarte).
  TextColumn get estado => text().withDefault(const Constant('pendiente'))();

  /// Antes de esta hora no se reintenta el envío automático (espera creciente).
  DateTimeColumn get proximoIntento => dateTime().nullable()();

  /// Código HTTP del rechazo permanente.
  IntColumn get codigoError => integer().nullable()();

  /// `recoleccion` o `combustible` (comparten cola, reintentos y dueño).
  TextColumn get tipo => text().withDefault(const Constant(tipoRecoleccion))();

  /// Cuerpo JSON de los registros que no son recolecciones.
  TextColumn get datos => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{syncUuid};
}

/// Posiciones GPS capturadas en ruta y aún no confirmadas por el backend:
/// sobreviven al cierre de la app.
class PendingPings extends Table {
  TextColumn get pingUuid => text()();

  /// Usuario que las capturó; solo se envían con su sesión.
  IntColumn get userId => integer()();
  DateTimeColumn get capturadoEn => dateTime()();

  /// Cuerpo JSON del ping.
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{pingUuid};
}

/// Base de datos SQLite local del chofer.
@DriftDatabase(
  tables: <Type>[CachedRoutes, PendingCollectionsOutbox, PendingPings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _abrir());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) => m.createAll(),
    onUpgrade: (Migrator m, int desde, int hasta) async {
      if (desde < 2) {
        final t = pendingCollectionsOutbox;
        await m.addColumn(t, t.userId);
        await m.addColumn(t, t.estado);
        await m.addColumn(t, t.proximoIntento);
        await m.addColumn(t, t.codigoError);
      }
      if (desde < 3) {
        final t = pendingCollectionsOutbox;
        await m.addColumn(t, t.tipo);
        await m.addColumn(t, t.datos);
      }
      if (desde < 4) {
        await m.createTable(pendingPings);
      }
    },
  );

  static QueryExecutor _abrir() => driftDatabase(
    name: 'ecoruta',
    // En web requiere `sqlite3.wasm` y `drift_worker.js` dentro de `web/`.
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );

  // --- Ruta en caché ---

  /// Guarda (o reemplaza) la ruta del día; deja solo la última.
  Future<void> guardarRuta({
    required int rutaId,
    required String fechaProgramada,
    required String payload,
  }) {
    return transaction(() async {
      await (delete(
        cachedRoutes,
      )..where((CachedRoutes t) => t.rutaId.equals(rutaId).not())).go();
      await into(cachedRoutes).insertOnConflictUpdate(
        CachedRoutesCompanion.insert(
          rutaId: Value<int>(rutaId),
          fechaProgramada: fechaProgramada,
          payload: payload,
          guardadaEn: DateTime.now(),
        ),
      );
    });
  }

  /// Última ruta guardada (null si no hay).
  Future<CachedRoute?> rutaGuardada() {
    return (select(cachedRoutes)
          ..orderBy(<OrderClauseGenerator<CachedRoutes>>[
            (CachedRoutes t) => OrderingTerm.desc(t.guardadaEn),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> borrarRutas() => delete(cachedRoutes).go();

  // --- Cola de posiciones GPS ---

  /// Tope de posiciones guardadas sin enviar; se descartan las más antiguas.
  static const int maxPings = 2000;

  Future<void> guardarPing(PendingPingsCompanion fila) async {
    await into(pendingPings).insert(fila, mode: InsertMode.insertOrIgnore);
    await customStatement(
      'DELETE FROM pending_pings WHERE ping_uuid NOT IN '
      '(SELECT ping_uuid FROM pending_pings ORDER BY capturado_en DESC LIMIT $maxPings)',
    );
  }

  Future<List<PendingPing>> pingsPendientes(int userId) =>
      (select(pendingPings)
            ..where((PendingPings t) => t.userId.equals(userId))
            ..orderBy(<OrderClauseGenerator<PendingPings>>[
              (PendingPings t) => OrderingTerm.asc(t.capturadoEn),
            ]))
          .get();

  Future<void> borrarPings(Iterable<String> uuids) => (delete(
    pendingPings,
  )..where((PendingPings t) => t.pingUuid.isIn(uuids))).go();

  // --- Cola de recolecciones ---

  Future<void> encolarRecoleccion(PendingCollectionsOutboxCompanion fila) =>
      into(pendingCollectionsOutbox)
          .insert(fila, mode: InsertMode.insertOrIgnore);

  /// Recolecciones por enviar (las rechazadas de forma permanente no cuentan).
  /// Con [userId] solo las de ese usuario.
  Future<List<PendingCollection>> recoleccionesPendientes({int? userId}) {
    return (select(pendingCollectionsOutbox)
          ..where(
            (PendingCollectionsOutbox t) =>
                t.estado.equals(estadoPendiente) &
                (userId == null
                    ? const Constant(true)
                    : t.userId.equals(userId)),
          )
          ..orderBy(<OrderClauseGenerator<PendingCollectionsOutbox>>[
            (PendingCollectionsOutbox t) => OrderingTerm.asc(t.collectedAt),
          ]))
        .get();
  }

  /// Recolecciones que el servidor rechazó de forma permanente.
  Future<List<PendingCollection>> recoleccionesFallidas({int? userId}) {
    return (select(pendingCollectionsOutbox)
          ..where(
            (PendingCollectionsOutbox t) =>
                t.estado.equals(estadoFallida) &
                (userId == null
                    ? const Constant(true)
                    : t.userId.equals(userId)),
          )
          ..orderBy(<OrderClauseGenerator<PendingCollectionsOutbox>>[
            (PendingCollectionsOutbox t) => OrderingTerm.asc(t.collectedAt),
          ]))
        .get();
  }

  /// Recolecciones pendientes de otras cuentas, retenidas en este teléfono.
  Future<int> recoleccionesDeOtros(int userId) async {
    final filas =
        await (select(pendingCollectionsOutbox)..where(
              (PendingCollectionsOutbox t) =>
                  t.estado.equals(estadoPendiente) &
                  t.userId.equals(userId).not() &
                  t.userId.equals(0).not(),
            ))
            .get();
    return filas.length;
  }

  /// Las filas anteriores al campo `userId` pasan a [userId].
  Future<void> adoptarHuerfanas(int userId) =>
      (update(pendingCollectionsOutbox)
            ..where((PendingCollectionsOutbox t) => t.userId.equals(0)))
          .write(PendingCollectionsOutboxCompanion(userId: Value<int>(userId)));

  /// Quita de la cola las recolecciones ya confirmadas por el backend.
  Future<void> quitarRecolecciones(Iterable<String> uuids) => (delete(
    pendingCollectionsOutbox,
  )..where((PendingCollectionsOutbox t) => t.syncUuid.isIn(uuids))).go();

  /// Anota un intento fallido de envío (red, tiempo agotado o 5xx) y, si se
  /// indica, la hora antes de la cual no se reintenta automáticamente.
  Future<void> registrarFallo(
    Iterable<String> uuids,
    String error, {
    DateTime? proximoIntento,
  }) {
    return customUpdate(
      'UPDATE pending_collections SET intentos = intentos + 1, '
      'ultimo_error = ?, proximo_intento = ? '
      'WHERE sync_uuid IN (${uuids.map((_) => '?').join(', ')})',
      variables: <Variable<Object>>[
        Variable<String>(error),
        Variable<DateTime>(proximoIntento),
        for (final String u in uuids) Variable<String>(u),
      ],
      updates: <TableInfo<Table, Object?>>{pendingCollectionsOutbox},
    );
  }

  /// Marca como fallidas (rechazo permanente): salen del envío automático.
  Future<void> marcarFallidas(
    Iterable<String> uuids,
    String error, {
    int? codigo,
  }) =>
      (update(
        pendingCollectionsOutbox,
      )..where((PendingCollectionsOutbox t) => t.syncUuid.isIn(uuids))).write(
        PendingCollectionsOutboxCompanion(
          estado: const Value<String>(estadoFallida),
          ultimoError: Value<String?>(error),
          codigoError: Value<int?>(codigo),
          proximoIntento: const Value<DateTime?>(null),
        ),
      );

  /// Devuelve una fallida a la cola de envío con los contadores en cero.
  Future<void> reintentarFallida(String uuid) =>
      (update(
        pendingCollectionsOutbox,
      )..where((PendingCollectionsOutbox t) => t.syncUuid.equals(uuid))).write(
        const PendingCollectionsOutboxCompanion(
          estado: Value<String>(estadoPendiente),
          intentos: Value<int>(0),
          ultimoError: Value<String?>(null),
          codigoError: Value<int?>(null),
          proximoIntento: Value<DateTime?>(null),
        ),
      );
}

/// Valores de `pending_collections.tipo`.
const String tipoRecoleccion = 'recoleccion';
const String tipoCombustible = 'combustible';

/// Valores de `pending_collections.estado`.
const String estadoPendiente = 'pendiente';
const String estadoFallida = 'fallida';

/// Base local compartida. Las pruebas la reemplazan por una en memoria.
final appDatabaseProvider = Provider<AppDatabase>((Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
