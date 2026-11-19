import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../data/ruta_chofer_repository.dart';
import 'sync_outbox_service.dart';

/// Jornada del chofer: la ruta del día (si hay) y de dónde vino.
class JornadaChofer {
  const JornadaChofer({this.ruta, this.desdeCache = false});

  final RutaActiva? ruta;

  /// `true` si no hubo conexión y se muestra la copia guardada en el teléfono.
  final bool desdeCache;
}

final rutaActivaProvider =
    AsyncNotifierProvider<RutaActivaNotifier, JornadaChofer>(
      RutaActivaNotifier.new,
    );

/// Ruta activa del chofer con soporte offline: la descarga del backend y la
/// guarda en Drift (`CachedRoutes`); sin señal usa la copia guardada. Las
/// recolecciones se aplican de forma optimista y pasan por la cola offline.
class RutaActivaNotifier extends AsyncNotifier<JornadaChofer> {
  Timer? _pollingTimer;

  AppDatabase get _db => ref.read(appDatabaseProvider);

  @override
  Future<JornadaChofer> build() async {
    _pollingTimer?.cancel();
    final intervalo = ref.watch(intervaloPollingRutaChoferProvider);
    if (intervalo != null) {
      _pollingTimer = Timer.periodic(
        intervalo,
        (_) => unawaited(_consultarActualizacion()),
      );
      ref.onDispose(() {
        _pollingTimer?.cancel();
        _pollingTimer = null;
      });
    }

    // Cuando la cola se vacía, se quitan las marcas "por sincronizar".
    ref.listen<SyncState>(syncOutboxProvider, (
      SyncState? antes,
      SyncState ahora,
    ) {
      if (antes != null && ahora.pendientes < antes.pendientes) {
        _refrescarMarcasPendientes();
      }
    });

    RutaActiva? ruta;
    var desdeCache = false;
    try {
      ruta = await ref.read(rutaChoferRepositoryProvider).rutaActiva();
    } on ApiException catch (e) {
      if (e.statusCode != null) {
        rethrow;
      }
      final guardada = await _db.rutaGuardada();
      if (guardada == null) {
        rethrow;
      }
      ruta = RutaActiva.fromJson(
        jsonDecode(guardada.payload) as Map<String, dynamic>,
      );
      desdeCache = true;
    }

    if (ruta == null) {
      await _db.borrarRutas();
      return const JornadaChofer();
    }
    ruta = await _aplicarPendientes(ruta);
    await _guardar(ruta);
    return JornadaChofer(ruta: ruta, desdeCache: desdeCache);
  }

  /// Consulta silenciosamente si el administrador asignó o actualizó una ruta.
  Future<void> _consultarActualizacion() async {
    final actual = state.value?.ruta;
    if (actual != null && actual.estado == EstadoRuta.enCurso) {
      return;
    }
    try {
      final remota = await ref.read(rutaChoferRepositoryProvider).rutaActiva();
      if (!ref.mounted) {
        return;
      }
      if (remota == null) {
        if (actual != null) {
          await _db.borrarRutas();
          state = const AsyncData<JornadaChofer>(JornadaChofer());
        }
        return;
      }
      final conPendientes = await _aplicarPendientes(remota);
      if (!ref.mounted) {
        return;
      }
      await _guardar(conPendientes);
      state = AsyncData<JornadaChofer>(JornadaChofer(ruta: conPendientes));
    } on ApiException {
      // Sin red o error puntual: se conserva el estado actual hasta el próximo ciclo.
    }
  }

  /// Marca como recolectadas (y por sincronizar) las paradas que siguen en la
  /// cola offline; el backend aún no las conoce.
  Future<RutaActiva> _aplicarPendientes(RutaActiva ruta) async {
    final pendientes = <int, PendingCollection>{
      for (final PendingCollection p in await _db.recoleccionesPendientes())
        if (p.rutaId == ruta.id) p.puntoId: p,
    };
    return ruta.copyWith(
      paradas: <Parada>[
        for (final Parada p in ruta.paradas)
          if (pendientes[p.puntoId] case final PendingCollection r?)
            p.marcarRecolectada(
              hora: r.collectedAt,
              observaciones: r.observaciones,
              pendienteSincronizar: true,
            )
          else if (p.recolectada && p.pendienteSincronizar)
            p.marcarRecolectada(
              hora: p.horaReal ?? DateTime.now(),
              pendienteSincronizar: false,
            )
          else
            p,
      ],
    );
  }

  Future<void> _refrescarMarcasPendientes() async {
    final ruta = state.value?.ruta;
    if (ruta == null) {
      return;
    }
    final actualizada = await _aplicarPendientes(ruta);
    if (!ref.mounted) {
      return;
    }
    await _guardar(actualizada);
    _emitir(actualizada);
  }

  Future<void> _guardar(RutaActiva ruta) => _db.guardarRuta(
    rutaId: ruta.id,
    fechaProgramada: ruta.fechaProgramada,
    payload: jsonEncode(ruta.toJson()),
  );

  void _emitir(RutaActiva ruta) {
    state = AsyncData<JornadaChofer>(
      JornadaChofer(ruta: ruta, desdeCache: state.value?.desdeCache ?? false),
    );
  }

  /// Marca la parada como recolectada (contenedor vacío). La interfaz se
  /// actualiza al instante; el evento queda en la cola offline con su
  /// `sync_uuid` y la hora local exacta, y se envía cuando haya señal.
  Future<void> marcarRecolectada(Parada parada, {String? observaciones}) async {
    final ruta = state.value?.ruta;
    if (ruta == null || parada.recolectada) {
      return;
    }
    final hora = DateTime.now();
    final actualizada = ruta.copyWith(
      paradas: <Parada>[
        for (final Parada p in ruta.paradas)
          p.id == parada.id
              ? p.marcarRecolectada(
                  hora: hora,
                  observaciones: observaciones,
                  pendienteSincronizar: true,
                )
              : p,
      ],
    );
    _emitir(actualizada);
    await _guardar(actualizada);
    await ref
        .read(syncOutboxProvider.notifier)
        .encolar(
          rutaId: ruta.id,
          puntoId: parada.puntoId,
          collectedAt: hora,
          observaciones: observaciones,
        );
  }

  /// Inicia la ruta (`en_curso`); requiere conexión. Lanza `ApiException`.
  Future<void> iniciar() async {
    final ruta = state.value?.ruta;
    if (ruta == null) {
      return;
    }
    await ref.read(rutaChoferRepositoryProvider).iniciar(ruta.id);
    final actualizada = ruta.copyWith(estado: EstadoRuta.enCurso);
    await _guardar(actualizada);
    _emitir(actualizada);
  }

  /// Sincroniza la cola y finaliza la ruta (`completada`). Lanza
  /// `ApiException` si no hay conexión o quedan recolecciones sin enviar.
  Future<void> finalizar() async {
    final ruta = state.value?.ruta;
    if (ruta == null) {
      return;
    }
    final sincronizado = await ref
        .read(syncOutboxProvider.notifier)
        .sincronizar();
    if (!sincronizado) {
      throw const ApiException(
        'Quedan recolecciones sin sincronizar. Busca señal e inténtalo de nuevo.',
      );
    }
    await ref.read(rutaChoferRepositoryProvider).finalizar(ruta.id);
    final actualizada = ruta.copyWith(estado: EstadoRuta.completada);
    await _guardar(actualizada);
    _emitir(actualizada);
  }
}
