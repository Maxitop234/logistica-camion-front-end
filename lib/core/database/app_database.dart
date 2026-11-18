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

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{syncUuid};
}

/// Base de datos SQLite local del chofer.
@DriftDatabase(tables: <Type>[CachedRoutes, PendingCollectionsOutbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _abrir());

  @override
  int get schemaVersion => 1;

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

  // --- Cola de recolecciones ---

  Future<void> encolarRecoleccion(PendingCollectionsOutboxCompanion fila) =>
      into(pendingCollectionsOutbox)
          .insert(fila, mode: InsertMode.insertOrIgnore);

  Future<List<PendingCollection>> recoleccionesPendientes() {
    return (select(pendingCollectionsOutbox)
          ..orderBy(<OrderClauseGenerator<PendingCollectionsOutbox>>[
            (PendingCollectionsOutbox t) => OrderingTerm.asc(t.collectedAt),
          ]))
        .get();
  }

  /// Quita de la cola las recolecciones ya confirmadas por el backend.
  Future<void> quitarRecolecciones(Iterable<String> uuids) => (delete(
    pendingCollectionsOutbox,
  )..where((PendingCollectionsOutbox t) => t.syncUuid.isIn(uuids))).go();

  /// Anota un intento fallido de envío.
  Future<void> registrarFallo(Iterable<String> uuids, String error) {
    return customUpdate(
      'UPDATE pending_collections SET intentos = intentos + 1, '
      'ultimo_error = ? WHERE sync_uuid IN (${uuids.map((_) => '?').join(', ')})',
      variables: <Variable<Object>>[
        Variable<String>(error),
        for (final String u in uuids) Variable<String>(u),
      ],
      updates: <TableInfo<Table, Object?>>{pendingCollectionsOutbox},
    );
  }
}

/// Base local compartida. Las pruebas la reemplazan por una en memoria.
final appDatabaseProvider = Provider<AppDatabase>((Ref ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
