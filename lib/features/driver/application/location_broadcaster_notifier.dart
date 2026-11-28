import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../navegacion/domain/geo.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../../auth/application/auth_notifier.dart';
import '../data/gps_location_source.dart';
import '../data/gps_repository.dart';
import 'ruta_activa_notifier.dart';
import 'ubicacion_prueba_notifier.dart';

/// Intervalo objetivo de envío de la posición GPS del chofer (10 s).
const Duration intervaloGps = Duration(seconds: 10);

const int _maxColaPings = 200;

/// Estado operativo de la transmisión GPS del chofer.
enum EstadoTransmisionGps {
  iniciando,
  activo,
  permisoDenegado,
  servicioDesactivado,
  sinSensor,
  errorRed,
}

/// Estado observable de la transmisión GPS mientras la ruta está `en_curso`.
class TransmisionGps {
  const TransmisionGps({
    required this.estado,
    this.posicion,
    this.velocidadKmh = 0,
    this.precisionM,
    this.envios = 0,
    this.pendientesCola = 0,
    this.ultimoEnvio,
    this.ultimoError,
    this.permisoPermanente = false,
  });

  final EstadoTransmisionGps estado;
  final GeoPunto? posicion;
  final double velocidadKmh;
  final double? precisionM;
  final int envios;
  final int pendientesCola;
  final DateTime? ultimoEnvio;
  final String? ultimoError;
  final bool permisoPermanente;

  bool get activo => estado == EstadoTransmisionGps.activo;

  TransmisionGps copyWith({
    EstadoTransmisionGps? estado,
    GeoPunto? posicion,
    double? velocidadKmh,
    double? precisionM,
    int? envios,
    int? pendientesCola,
    DateTime? ultimoEnvio,
    String? ultimoError,
    bool limpiarError = false,
    bool? permisoPermanente,
  }) => TransmisionGps(
    estado: estado ?? this.estado,
    posicion: posicion ?? this.posicion,
    velocidadKmh: velocidadKmh ?? this.velocidadKmh,
    precisionM: precisionM ?? this.precisionM,
    envios: envios ?? this.envios,
    pendientesCola: pendientesCola ?? this.pendientesCola,
    ultimoEnvio: ultimoEnvio ?? this.ultimoEnvio,
    ultimoError: limpiarError ? null : (ultimoError ?? this.ultimoError),
    permisoPermanente: permisoPermanente ?? this.permisoPermanente,
  );
}

final locationBroadcasterProvider =
    NotifierProvider<LocationBroadcasterNotifier, TransmisionGps?>(
      LocationBroadcasterNotifier.new,
    );

/// Transmisión GPS real del chofer hacia `POST /api/v1/gps/ping`.
///
/// Solo opera mientras la ruta activa está `en_curso` (y, con una ruta
/// pendiente de ubicación, hasta que el servidor la calcula), respetando el corte
/// automático fuera de ruta (Ley 21.719). Ante microcortes de señal conserva
/// los pings con `ping_uuid` en cola y los reintenta automáticamente y antes
/// de finalizar la ruta.
class LocationBroadcasterNotifier extends Notifier<TransmisionGps?> {
  static const Uuid _uuid = Uuid();

  StreamSubscription<LecturaGps>? _sub;
  Timer? _timer;
  final List<GpsPingPayload> _cola = <GpsPingPayload>[];
  bool _enviando = false;
  DateTime? _ultimaCapturaEncolada;
  int? _rutaActivaId;
  int _pasoDemo = 0;
  int? _duenoCola;

  /// La base local es un respaldo: si falla, la transmisión sigue en memoria.
  Future<void> _enBase(Future<void> Function(AppDatabase db) accion) async {
    try {
      await accion(ref.read(appDatabaseProvider));
    } on Object catch (_) {
      // Sin base local solo se pierde la persistencia tras cerrar la app.
    }
  }

  Future<void> _restaurar(int userId) => _enBase((AppDatabase db) async {
    final guardados = await db.pingsPendientes(userId);
    if (!ref.mounted || _duenoCola != userId || guardados.isEmpty) {
      return;
    }
    final enMemoria = <String>{for (final p in _cola) p.pingUuid};
    _cola.insertAll(0, <GpsPingPayload>[
      for (final fila in guardados)
        if (!enMemoria.contains(fila.pingUuid))
          GpsPingPayload.fromJson(
            jsonDecode(fila.payload) as Map<String, dynamic>,
          ),
    ]);
    await _vaciarColaInterna();
  });

  @override
  TransmisionGps? build() {
    final datosRuta = ref.watch(
      rutaActivaProvider.select(
        (AsyncValue<JornadaChofer> j) => (
          id: j.value?.ruta?.id,
          enCurso: j.value?.ruta?.estado == EstadoRuta.enCurso,
          pendiente: j.value?.ruta?.estado == EstadoRuta.pendienteUbicacion,
        ),
      ),
    );
    if (AppConfig.demoMode) {
      // Solo el cambio de modo reinicia la transmisión; mover el punto simulado
      // no debe hacerlo.
      ref.watch(
        ubicacionPruebaProvider.select((UbicacionPruebaState s) => s.modo),
      );
    }

    _detenerRecursos();
    ref.onDispose(_detenerRecursos);

    // Lo que quedó sin enviar antes de cerrar la app se retoma al abrirla.
    final userId = ref.watch(authProvider.select((s) => s?.userId));
    if (userId != _duenoCola) {
      _cola.clear();
      _duenoCola = userId;
      if (userId != null) {
        unawaited(Future<void>.microtask(() => _restaurar(userId)));
      }
    }

    if (datosRuta.pendiente && datosRuta.id != null) {
      _rutaActivaId = datosRuta.id;
      final rutaId = datosRuta.id!;
      unawaited(Future<void>.microtask(() => _ubicarRutaPendiente(rutaId)));
      return null;
    }

    if (!datosRuta.enCurso || datosRuta.id == null) {
      _rutaActivaId = null;
      _pasoDemo = 0;
      return null;
    }

    _rutaActivaId = datosRuta.id;
    final rutaId = datosRuta.id!;
    unawaited(Future<void>.microtask(() => _iniciarTransmision(rutaId)));

    return const TransmisionGps(estado: EstadoTransmisionGps.iniciando);
  }

  /// Con el permiso ya otorgado envía la posición hasta que el servidor
  /// calcula la ruta. Sin permiso espera al botón «Activar GPS».
  Future<void> _ubicarRutaPendiente(int rutaId) async {
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    final demo =
        AppConfig.demoMode && ref.read(ubicacionPruebaProvider).usaPuntoMapa;
    if (!demo && !await ref.read(gpsLocationSourceProvider).tienePermiso()) {
      return;
    }
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    await _enviarPosicionPendiente(rutaId);
    final intervalo = ref.mounted ? ref.read(intervaloGpsChoferProvider) : null;
    if (intervalo != null && _rutaActivaId == rutaId) {
      _timer?.cancel();
      _timer = Timer.periodic(
        intervalo,
        (_) => unawaited(_enviarPosicionPendiente(rutaId)),
      );
    }
  }

  Future<void> _enviarPosicionPendiente(int rutaId) async {
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    final prueba = AppConfig.demoMode
        ? ref.read(ubicacionPruebaProvider)
        : null;
    final lectura = prueba != null && prueba.usaPuntoMapa
        ? _lecturaDePrueba(prueba.punto)
        : await ref.read(gpsLocationSourceProvider).obtenerActual();
    if (lectura == null || !ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    // Pasa por la cola: sin señal se envía más tarde.
    await _encolarYEnviar(lectura, rutaId: rutaId);
    if (ref.mounted && _rutaActivaId == rutaId) {
      await ref.read(rutaActivaProvider.notifier).actualizar();
    }
  }

  /// Botón «Activar GPS» de una ruta pendiente: pide el permiso (o abre los
  /// ajustes) y envía la posición. Devuelve el estado del permiso.
  Future<EstadoPermisoGps> activarParaRutaPendiente() async {
    final rutaId = _rutaActivaId;
    final source = ref.read(gpsLocationSourceProvider);
    final permiso = await source.verificarYSolicitarPermiso();
    if (permiso == EstadoPermisoGps.denegadoPermanente ||
        permiso == EstadoPermisoGps.servicioDesactivado) {
      await source.abrirAjustes();
    } else if (permiso == EstadoPermisoGps.permitido &&
        rutaId != null &&
        ref.mounted) {
      await _ubicarRutaPendiente(rutaId);
    }
    return permiso;
  }

  void _detenerRecursos() {
    unawaited(_sub?.cancel());
    _sub = null;
    _timer?.cancel();
    _timer = null;
    _ultimaCapturaEncolada = null;
  }

  Future<void> _iniciarTransmision(int rutaId) async {
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }

    if (AppConfig.demoMode) {
      final prueba = ref.read(ubicacionPruebaProvider);
      if (prueba.usaPuntoMapa) {
        final intervalo = ref.read(intervaloGpsChoferProvider);
        state =
            (state ?? const TransmisionGps(estado: EstadoTransmisionGps.activo))
                .copyWith(
                  estado: EstadoTransmisionGps.activo,
                  limpiarError: true,
                );
        await _encolarYEnviar(_lecturaDePrueba(prueba.punto), rutaId: rutaId);
        if (!ref.mounted || _rutaActivaId != rutaId) {
          return;
        }
        if (intervalo != null) {
          _timer = Timer.periodic(intervalo, (_) {
            if (!ref.mounted || _rutaActivaId != rutaId) {
              return;
            }
            final actual = ref.read(ubicacionPruebaProvider);
            if (actual.usaPuntoMapa) {
              unawaited(
                _encolarYEnviar(_lecturaDePrueba(actual.punto), rutaId: rutaId),
              );
            }
          });
        }
        return;
      }
    }

    final source = ref.read(gpsLocationSourceProvider);
    final permiso = await source.verificarYSolicitarPermiso();
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }

    switch (permiso) {
      case EstadoPermisoGps.denegado:
        state =
            (state ??
                    const TransmisionGps(
                      estado: EstadoTransmisionGps.permisoDenegado,
                    ))
                .copyWith(
                  estado: EstadoTransmisionGps.permisoDenegado,
                  permisoPermanente: false,
                  ultimoError: 'Permiso de ubicación denegado. Actívalo para transmitir GPS en ruta.',
                );
        return;
      case EstadoPermisoGps.denegadoPermanente:
        state =
            (state ??
                    const TransmisionGps(
                      estado: EstadoTransmisionGps.permisoDenegado,
                    ))
                .copyWith(
                  estado: EstadoTransmisionGps.permisoDenegado,
                  permisoPermanente: true,
                  ultimoError: 'Permiso de ubicación bloqueado. Habilítalo en los ajustes del dispositivo.',
                );
        return;
      case EstadoPermisoGps.servicioDesactivado:
        state =
            (state ??
                    const TransmisionGps(
                      estado: EstadoTransmisionGps.servicioDesactivado,
                    ))
                .copyWith(
                  estado: EstadoTransmisionGps.servicioDesactivado,
                  ultimoError: 'El GPS del dispositivo está desactivado.',
                );
        return;
      case EstadoPermisoGps.noDisponible:
        state =
            (state ??
                    const TransmisionGps(
                      estado: EstadoTransmisionGps.sinSensor,
                    ))
                .copyWith(
                  estado: EstadoTransmisionGps.sinSensor,
                  ultimoError:
                      'Este dispositivo no expone un sensor GPS activo.',
                );
        return;
      case EstadoPermisoGps.permitido:
        break;
    }

    final intervalo = ref.read(intervaloGpsChoferProvider);
    final cadencia = intervalo ?? intervaloGps;

    state = (state ?? const TransmisionGps(estado: EstadoTransmisionGps.activo))
        .copyWith(estado: EstadoTransmisionGps.activo, limpiarError: true);

    _sub = source
        .iniciarSeguimiento(intervalo: cadencia)
        .listen(
          (LecturaGps lectura) =>
              _alRecibirLecturaStream(lectura, rutaId, cadencia),
          onError: (_) {
            if (!ref.mounted || _rutaActivaId != rutaId) {
              return;
            }
            state = state?.copyWith(
              estado: EstadoTransmisionGps.errorRed,
              ultimoError: 'No se pudo leer la ubicación del dispositivo.',
            );
          },
        );

    final inicial = await source.obtenerActual();
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    if (inicial != null && _ultimaCapturaEncolada == null) {
      await _encolarYEnviar(inicial, rutaId: rutaId);
    }

    if (intervalo != null) {
      _timer = Timer.periodic(
        intervalo,
        (_) => unawaited(_tick(rutaId, intervalo)),
      );
    }
  }

  Future<void> _tick(int rutaId, Duration intervalo) async {
    if (!ref.mounted || _rutaActivaId != rutaId) {
      return;
    }
    final ahora = DateTime.now();
    final faltaLecturaReciente =
        _ultimaCapturaEncolada == null ||
        ahora.difference(_ultimaCapturaEncolada!) >= intervalo;
    if (faltaLecturaReciente) {
      final lectura = await ref.read(gpsLocationSourceProvider).obtenerActual();
      if (!ref.mounted || _rutaActivaId != rutaId) {
        return;
      }
      if (lectura != null) {
        await _encolarYEnviar(lectura, rutaId: rutaId);
        return;
      }
    }
    if (_cola.isNotEmpty) {
      await _vaciarColaInterna();
    }
  }

  void _alRecibirLecturaStream(
    LecturaGps lectura,
    int rutaId,
    Duration cadencia,
  ) {
    if (!ref.mounted ||
        _rutaActivaId != rutaId ||
        !coordenadaValida(GeoPunto(lectura.latitud, lectura.longitud))) {
      return;
    }
    final ahora = DateTime.now();
    if (_ultimaCapturaEncolada != null &&
        ahora.difference(_ultimaCapturaEncolada!) < cadencia) {
      // Actualizamos posición visual local sin saturar la API antes del intervalo.
      state = state?.copyWith(
        posicion: GeoPunto(lectura.latitud, lectura.longitud),
        velocidadKmh: lectura.velocidadKmh,
        precisionM: lectura.precisionM,
      );
      return;
    }
    unawaited(_encolarYEnviar(lectura, rutaId: rutaId));
  }

  Future<void> _encolarYEnviar(
    LecturaGps lectura, {
    required int rutaId,
  }) async {
    if (!coordenadaValida(GeoPunto(lectura.latitud, lectura.longitud))) {
      // Una lectura no finita o fuera de rango no se envía ni se dibuja.
      return;
    }
    _ultimaCapturaEncolada = DateTime.now();

    if (_cola.length >= _maxColaPings) {
      _cola.removeAt(0);
    }
    final ping = GpsPingPayload(
      pingUuid: _uuid.v4(),
      rutaId: rutaId,
      latitud: lectura.latitud,
      longitud: lectura.longitud,
      velocidadKmh: lectura.velocidadKmh,
      precisionM: lectura.precisionM,
      capturadoEn: lectura.capturadoEn,
      simulado: lectura.simulado,
    );
    _cola.add(ping);
    final userId = _duenoCola;
    if (userId != null) {
      await _enBase(
        (AppDatabase db) => db.guardarPing(
          PendingPingsCompanion.insert(
            pingUuid: ping.pingUuid,
            userId: userId,
            capturadoEn: ping.capturadoEn,
            payload: jsonEncode(ping.toJson()),
          ),
        ),
      );
      if (!ref.mounted) {
        return;
      }
    }

    state = state?.copyWith(
      posicion: GeoPunto(lectura.latitud, lectura.longitud),
      velocidadKmh: lectura.velocidadKmh,
      precisionM: lectura.precisionM,
      pendientesCola: _cola.length,
    );

    await _vaciarColaInterna();
  }

  Future<void> _vaciarColaInterna() async {
    if (_enviando || _cola.isEmpty) {
      return;
    }
    _enviando = true;
    final lote = List<GpsPingPayload>.from(_cola);
    final uuids = <String>{for (final GpsPingPayload p in lote) p.pingUuid};
    try {
      await ref.read(gpsRepositoryProvider).enviarPings(lote);
      _cola.removeWhere((GpsPingPayload p) => uuids.contains(p.pingUuid));
      await _enBase((AppDatabase db) => db.borrarPings(uuids));
      if (!ref.mounted) {
        return;
      }
      state = state?.copyWith(
        estado: EstadoTransmisionGps.activo,
        envios: (state?.envios ?? 0) + lote.length,
        pendientesCola: _cola.length,
        ultimoEnvio: DateTime.now(),
        limpiarError: true,
      );
    } on ApiException catch (e) {
      // Rechazos definitivos (403 modo demo, 409 fuera de horario, 422) se descartan.
      if (e.statusCode == 403 || e.statusCode == 409 || e.statusCode == 422) {
        _cola.removeWhere((GpsPingPayload p) => uuids.contains(p.pingUuid));
        await _enBase((AppDatabase db) => db.borrarPings(uuids));
      }
      if (!ref.mounted) {
        return;
      }
      state = state?.copyWith(
        estado: EstadoTransmisionGps.errorRed,
        pendientesCola: _cola.length,
        ultimoError: e.message,
      );
    } finally {
      _enviando = false;
    }
  }

  /// Reintenta el envío de todos los pings pendientes en cola (usado antes de
  /// finalizar la ruta para no perder tramos tras microcortes de señal).
  Future<void> vaciarCola() => _vaciarColaInterna();

  /// Vuelve a verificar permisos y activar el GPS si el chofer los otorgó.
  Future<void> reintentarPermiso() async {
    final rutaId = _rutaActivaId;
    if (rutaId == null) {
      return;
    }
    _detenerRecursos();
    state = state?.copyWith(
      estado: EstadoTransmisionGps.iniciando,
      limpiarError: true,
    );
    await _iniciarTransmision(rutaId);
  }

  /// Solo en celular tiene sentido abrir los ajustes del sistema; en
  /// escritorio y web no hacen nada y el botón se oculta.
  static bool get puedeAbrirAjustes =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Solo demo: envía [punto] como si fuera una lectura GPS real (el backend
  /// la marca como simulada). No hace nada fuera del modo demostración ni si
  /// la ruta no está en curso.
  Future<void> emitirPosicionSimulada(
    GeoPunto punto, {
    double velocidadKmh = 0,
  }) async {
    final rutaId = _rutaActivaId;
    if (!AppConfig.demoMode || rutaId == null || state == null) {
      return;
    }
    await _encolarYEnviar(
      LecturaGps(
        latitud: punto.latitud,
        longitud: punto.longitud,
        velocidadKmh: velocidadKmh,
        precisionM: 5,
        capturadoEn: DateTime.now().toUtc(),
        simulado: true,
      ),
      rutaId: rutaId,
    );
  }

  /// Abre los ajustes de ubicación/app del sistema operativo.
  Future<void> abrirAjustesGps() =>
      ref.read(gpsLocationSourceProvider).abrirAjustes();

  LecturaGps _lecturaDePrueba(GeoPunto punto) => LecturaGps(
    latitud: punto.latitud,
    longitud: punto.longitud,
    velocidadKmh: 0,
    precisionM: 5,
    capturadoEn: DateTime.now().toUtc(),
    simulado: true,
  );

  /// Exclusivo del ambiente de demostración (`--dart-define=APP_DEMO_MODE=true`).
  /// En el ambiente de la empresa (`AppConfig.demoMode == false`) no ejecuta nada.
  Future<void> emitirPasoSimuladoDemo() async {
    if (!AppConfig.demoMode) {
      return;
    }
    final ruta = ref.read(rutaActivaProvider).value?.ruta;
    if (ruta == null ||
        ruta.estado != EstadoRuta.enCurso ||
        ruta.paradas.isEmpty) {
      return;
    }
    final siguiente = ruta.siguienteParada;
    final atendidas = ruta.paradas.where((Parada p) => p.recolectada);
    final desde = atendidas.isEmpty
        ? ruta.paradas.first.ubicacion
        : atendidas.last.ubicacion;
    final hasta = siguiente?.ubicacion ?? desde;
    _pasoDemo = (_pasoDemo + 1) % 5;
    final t = _pasoDemo / 4.0;
    final lectura = LecturaGps(
      latitud: desde.latitud + (hasta.latitud - desde.latitud) * t,
      longitud: desde.longitud + (hasta.longitud - desde.longitud) * t,
      velocidadKmh: siguiente == null ? 0 : 26.0,
      precisionM: 8.0,
      capturadoEn: DateTime.now().toUtc(),
      simulado: true,
    );
    await _encolarYEnviar(lectura, rutaId: ruta.id);
  }
}
