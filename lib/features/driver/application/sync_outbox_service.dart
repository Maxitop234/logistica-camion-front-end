import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../data/ruta_chofer_repository.dart';

/// Estado de la cola offline de recolecciones.
class SyncState {
  const SyncState({
    this.pendientes = 0,
    this.sincronizando = false,
    this.ultimaSincronizacion,
    this.ultimoError,
  });

  final int pendientes;
  final bool sincronizando;
  final DateTime? ultimaSincronizacion;
  final String? ultimoError;

  SyncState copyWith({
    int? pendientes,
    bool? sincronizando,
    DateTime? ultimaSincronizacion,
    String? ultimoError,
    bool limpiarError = false,
  }) {
    return SyncState(
      pendientes: pendientes ?? this.pendientes,
      sincronizando: sincronizando ?? this.sincronizando,
      ultimaSincronizacion: ultimaSincronizacion ?? this.ultimaSincronizacion,
      ultimoError: limpiarError ? null : (ultimoError ?? this.ultimoError),
    );
  }
}

/// Cada cuánto se reintenta vaciar la cola mientras quedan pendientes.
const Duration intervaloReintentoSync = Duration(seconds: 30);

final syncOutboxProvider = NotifierProvider<SyncOutboxService, SyncState>(
  SyncOutboxService.new,
);

/// Patrón outbox: las recolecciones se escriben primero en Drift
/// (`pending_collections`) y luego se envían a
/// `POST /api/v1/rutas/{ruta}/sincronizar-lote`. Si no hay señal quedan en la
/// cola y se reintenta cada [intervaloReintentoSync] o con "Sincronizar ahora".
class SyncOutboxService extends Notifier<SyncState> {
  Timer? _timer;
  Future<bool>? _enCurso;

  @override
  SyncState build() {
    _timer = Timer.periodic(intervaloReintentoSync, (_) {
      if (state.pendientes > 0) {
        unawaited(sincronizar());
      }
    });
    ref.onDispose(() => _timer?.cancel());
    unawaited(_contar());
    return const SyncState();
  }

  AppDatabase get _db => ref.read(appDatabaseProvider);

  Future<void> _contar() async {
    final pendientes = (await _db.recoleccionesPendientes()).length;
    if (ref.mounted) {
      state = state.copyWith(pendientes: pendientes);
    }
  }

  /// Agrega una recolección a la cola (con UUID v4 nuevo) e intenta enviarla.
  /// Devuelve el `sync_uuid` generado.
  Future<String> encolar({
    required int rutaId,
    required int puntoId,
    required DateTime collectedAt,
    String? observaciones,
  }) async {
    final uuid = const Uuid().v4();
    await _db.encolarRecoleccion(
      PendingCollectionsOutboxCompanion.insert(
        syncUuid: uuid,
        rutaId: rutaId,
        puntoId: puntoId,
        collectedAt: collectedAt,
        observaciones: Value<String?>(observaciones),
      ),
    );
    await _contar();
    unawaited(sincronizar());
    return uuid;
  }

  /// Vacía la cola hacia el backend. Devuelve `true` si quedó vacía.
  /// Si ya hay una sincronización en curso, espera esa misma.
  Future<bool> sincronizar() => _enCurso ??= _sincronizar().whenComplete(() {
    _enCurso = null;
  });

  Future<bool> _sincronizar() async {
    final pendientes = await _db.recoleccionesPendientes();
    if (pendientes.isEmpty) {
      state = state.copyWith(pendientes: 0, limpiarError: true);
      return true;
    }
    state = state.copyWith(sincronizando: true);

    final porRuta = <int, List<PendingCollection>>{};
    for (final PendingCollection p in pendientes) {
      porRuta.putIfAbsent(p.rutaId, () => <PendingCollection>[]).add(p);
    }

    String? error;
    final repo = ref.read(rutaChoferRepositoryProvider);
    for (final MapEntry<int, List<PendingCollection>> lote in porRuta.entries) {
      final uuids = lote.value.map((PendingCollection p) => p.syncUuid);
      try {
        await repo.sincronizarLote(lote.key, lote.value);
        await _db.quitarRecolecciones(uuids);
      } on ApiException catch (e) {
        error = e.statusCode == null
            ? 'Sin conexión. Se reintentará automáticamente.'
            : e.message;
        await _db.registrarFallo(uuids, e.message);
      } on FormatException {
        // Respuesta no interpretable: se conserva la cola y se reintenta.
        error = 'Respuesta inesperada del servidor. Se reintentará.';
        await _db.registrarFallo(uuids, error);
      }
    }

    if (!ref.mounted) {
      return error == null;
    }
    final restantes = (await _db.recoleccionesPendientes()).length;
    if (!ref.mounted) {
      return restantes == 0;
    }
    state = SyncState(
      pendientes: restantes,
      sincronizando: false,
      ultimaSincronizacion: error == null
          ? DateTime.now()
          : state.ultimaSincronizacion,
      ultimoError: error,
    );
    return restantes == 0;
  }
}
