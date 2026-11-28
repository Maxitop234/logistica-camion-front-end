import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../auth/application/auth_notifier.dart';
import '../../navegacion/domain/geo.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../data/gps_location_source.dart';
import '../data/ruta_chofer_repository.dart';
import 'notificaciones_chofer_notifier.dart';
import 'sync_outbox_service.dart';
import 'ubicacion_prueba_notifier.dart';

/// Jornada del chofer: la ruta del día (si hay) y de dónde vino.
class JornadaChofer {
  const JornadaChofer({this.ruta, this.desdeCache = false, this.cancelada});

  final RutaActiva? ruta;

  /// Ruta que el administrador canceló y que el chofer aún no ha visto.
  final RutaCancelada? cancelada;

  /// `true` si no hubo conexión y se muestra la copia guardada en el teléfono.
  final bool desdeCache;
}

/// Preferencia con el id de la última cancelación que el chofer ya vio.
const String _claveCancelacionVista = 'ruta_cancelada_vista';

/// Lo máximo que se espera al GPS al iniciar la ruta; después se inicia igual
/// y el servidor ordena desde la última posición conocida.
const Duration esperaGpsAlIniciar = Duration(seconds: 8);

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
    // Otro usuario en el mismo teléfono: la ruta y el avance se recargan.
    final userId = ref.watch(authProvider.select((s) => s?.userId));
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
      if (antes != null &&
          (ahora.pendientes < antes.pendientes ||
              ahora.fallidas.length != antes.fallidas.length)) {
        unawaited(_refrescarMarcasPendientes());
      }
      if (antes != null && ahora.fallidas.length > antes.fallidas.length) {
        // Un rechazo suele significar que la ruta cambió (p. ej. se canceló).
        unawaited(_consultarActualizacion());
      }
    });

    RutaActiva? ruta;
    RutaCancelada? cancelada;
    var desdeCache = false;
    try {
      final respuesta = await ref
          .read(rutaChoferRepositoryProvider)
          .consultar();
      ruta = respuesta.ruta;
      cancelada = _noVista(respuesta.cancelada);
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
      return JornadaChofer(cancelada: cancelada);
    }
    ruta = await _aplicarPendientes(ruta, userId);
    await _guardar(ruta);
    return JornadaChofer(ruta: ruta, desdeCache: desdeCache);
  }

  /// Devuelve [aviso] solo si el chofer aún no lo confirmó.
  RutaCancelada? _noVista(RutaCancelada? aviso) {
    if (aviso == null) {
      return null;
    }
    final vista = ref
        .read(sharedPreferencesProvider)
        .getInt(_claveCancelacionVista);
    return vista == aviso.id ? null : aviso;
  }

  /// El chofer vio el aviso de cancelación: no se vuelve a mostrar.
  Future<void> confirmarCancelacion() async {
    final aviso = state.value?.cancelada;
    if (aviso == null) {
      return;
    }
    await ref
        .read(sharedPreferencesProvider)
        .setInt(_claveCancelacionVista, aviso.id);
    if (ref.mounted) {
      state = const AsyncData<JornadaChofer>(JornadaChofer());
    }
  }

  /// Vuelve a consultar ya la ruta (p. ej. tras enviar la primera posición).
  Future<void> actualizar() => _consultarActualizacion();

  /// Consulta silenciosamente si el administrador asignó, actualizó o
  /// canceló una ruta. Con la ruta en curso solo reacciona a su cancelación:
  /// el avance local (optimista) no se pisa.
  Future<void> _consultarActualizacion() async {
    final actual = state.value?.ruta;
    final enCurso = actual != null && actual.estado == EstadoRuta.enCurso;
    try {
      final respuesta = await ref
          .read(rutaChoferRepositoryProvider)
          .consultar();
      // Si la ruta cambió durante la consulta (p. ej. se inició o finalizó),
      // la respuesta ya está vieja: se espera al próximo ciclo.
      if (!ref.mounted || !identical(state.value?.ruta, actual)) {
        return;
      }
      final remota = respuesta.ruta;
      final cancelada = _noVista(respuesta.cancelada);
      if (enCurso) {
        // El backend ya no la tiene activa (cancelada o finalizada): se cierra.
        if (remota == null) {
          await _db.borrarRutas();
          if (!ref.mounted) {
            return;
          }
          state = AsyncData<JornadaChofer>(
            JornadaChofer(
              cancelada: cancelada?.id == actual.id ? cancelada : null,
            ),
          );
        }
        return;
      }
      if (remota == null) {
        if (actual != null) {
          await _db.borrarRutas();
        }
        if (actual != null || cancelada?.id != state.value?.cancelada?.id) {
          state = AsyncData<JornadaChofer>(JornadaChofer(cancelada: cancelada));
        }
        return;
      }
      final conPendientes = await _aplicarPendientes(remota);
      if (!ref.mounted) {
        return;
      }
      await _guardar(conPendientes);
      if (actual?.estado == EstadoRuta.pendienteUbicacion &&
          conPendientes.estado != EstadoRuta.pendienteUbicacion) {
        // El servidor dejó el aviso «Tu ruta está lista».
        ref.invalidate(notificacionesChoferProvider);
      }
      state = AsyncData<JornadaChofer>(JornadaChofer(ruta: conPendientes));
    } on ApiException {
      // Sin red o error puntual: se conserva el estado actual hasta el próximo ciclo.
    }
  }

  /// Marca como recolectadas (y por sincronizar) las paradas que siguen en la
  /// cola offline; el backend aún no las conoce.
  Future<RutaActiva> _aplicarPendientes(RutaActiva ruta, [int? userId]) async {
    final uid = userId ?? ref.read(authProvider)?.userId;
    // Sin usuario conocido no se mezcla ninguna cola con la ruta.
    final pendientes = <int, PendingCollection>{
      if (uid != null)
        for (final PendingCollection p in await _db.recoleccionesPendientes(
          userId: uid,
        ))
          if (p.rutaId == ruta.id) p.puntoId: p,
    };
    // Una recolección rechazada por el servidor no está hecha: la parada
    // vuelve a quedar pendiente.
    final fallidas = <int>{
      if (uid != null)
        for (final PendingCollection p in await _db.recoleccionesFallidas(
          userId: uid,
        ))
          if (p.rutaId == ruta.id) p.puntoId,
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
          else if (p.recolectada &&
              p.pendienteSincronizar &&
              fallidas.contains(p.puntoId))
            p.desmarcarRecolectada()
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
    // Si mientras tanto la ruta cambió (iniciada, finalizada o cancelada), no
    // se vuelve a emitir la copia vieja.
    if (!ref.mounted || !identical(state.value?.ruta, ruta)) {
      return;
    }
    _emitir(actualizada);
    await _guardar(actualizada);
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
  ///
  /// Envía la posición actual del chofer para que el servidor ordene las
  /// paradas desde ahí (la más cercana primero) y adopta ese orden.
  Future<void> iniciar() async {
    final ruta = state.value?.ruta;
    if (ruta == null) {
      return;
    }
    final posicion = await _posicionParaOrdenar();
    final iniciada = await ref
        .read(rutaChoferRepositoryProvider)
        .iniciar(ruta.id, posicion: posicion);
    final actualizada = iniciada == null
        ? ruta.copyWith(estado: EstadoRuta.enCurso)
        : await _aplicarPendientes(iniciada);
    if (!ref.mounted) {
      return;
    }
    await _guardar(actualizada);
    _emitir(actualizada);
  }

  /// Posición del chofer al iniciar: la misma que luego transmite el GPS (el
  /// punto de prueba en demostración o una lectura del dispositivo). Sin
  /// permiso, sin señal o si tarda más de [esperaGpsAlIniciar], null: el
  /// servidor usa la última posición conocida o la planta.
  Future<GeoPunto?> _posicionParaOrdenar() async {
    final prueba = ref.read(ubicacionPruebaProvider);
    if (prueba.usaPuntoMapa) {
      return prueba.punto;
    }
    final fuente = ref.read(gpsLocationSourceProvider);
    try {
      final permiso = await fuente.verificarYSolicitarPermiso();
      if (permiso != EstadoPermisoGps.permitido) {
        return null;
      }
      final lectura = await fuente.obtenerActual().timeout(
        esperaGpsAlIniciar,
        onTimeout: () => null,
      );
      if (lectura == null) {
        return null;
      }
      final punto = GeoPunto(lectura.latitud, lectura.longitud);
      return coordenadaValida(punto) ? punto : null;
    } on Object {
      return null;
    }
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
    // La ruta terminó: se quita de la caché local y la pantalla pasa al
    // estado sin ruta; luego se consulta si el administrador asignó otra.
    await _db.borrarRutas();
    if (!ref.mounted) {
      return;
    }
    state = const AsyncData<JornadaChofer>(JornadaChofer());
    unawaited(_consultarActualizacion());
  }
}
