import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../auth/application/auth_notifier.dart';
import '../../combustible/data/combustible_repository.dart';
import '../data/ruta_chofer_repository.dart';

/// Estado de la cola offline de recolecciones del usuario con sesión activa.
class SyncState {
  const SyncState({
    this.pendientes = 0,
    this.sincronizando = false,
    this.ultimaSincronizacion,
    this.ultimoError,
    this.fallidas = const <PendingCollection>[],
    this.retenidas = 0,
  });

  /// Recolecciones del usuario aún por enviar.
  final int pendientes;
  final bool sincronizando;
  final DateTime? ultimaSincronizacion;
  final String? ultimoError;

  /// Recolecciones que el servidor rechazó de forma permanente: el chofer
  /// decide si las reintenta o las descarta.
  final List<PendingCollection> fallidas;

  /// Recolecciones pendientes de otra cuenta, retenidas en este teléfono
  /// hasta que esa cuenta vuelva a iniciar sesión.
  final int retenidas;

  SyncState copyWith({
    int? pendientes,
    bool? sincronizando,
    DateTime? ultimaSincronizacion,
    String? ultimoError,
    bool limpiarError = false,
    List<PendingCollection>? fallidas,
    int? retenidas,
  }) {
    return SyncState(
      pendientes: pendientes ?? this.pendientes,
      sincronizando: sincronizando ?? this.sincronizando,
      ultimaSincronizacion: ultimaSincronizacion ?? this.ultimaSincronizacion,
      ultimoError: limpiarError ? null : (ultimoError ?? this.ultimoError),
      fallidas: fallidas ?? this.fallidas,
      retenidas: retenidas ?? this.retenidas,
    );
  }
}

/// Cada cuánto se revisa si hay recolecciones listas para reintentar.
const Duration intervaloReintentoSync = Duration(seconds: 30);

/// Espera tras el primer fallo y tope de la espera creciente.
const Duration esperaInicialSync = Duration(seconds: 30);
const Duration esperaMaximaSync = Duration(minutes: 10);

/// Reintentos máximos ante errores 5xx antes de dar el envío por fallido. Los
/// errores de red no tienen tope: sin señal la recolección nunca se pierde.
const int maxIntentosServidor = 8;

/// Espera antes del siguiente intento tras [intentos] fallos (duplica cada
/// vez, con tope [esperaMaximaSync]).
Duration esperaReintento(int intentos) {
  var espera = esperaInicialSync;
  for (var i = 1; i < intentos; i++) {
    espera *= 2;
    if (espera >= esperaMaximaSync) {
      return esperaMaximaSync;
    }
  }
  return espera;
}

/// `true` si el error puede resolverse reintentando: sin red, tiempo agotado,
/// 408, 429 o 5xx. El resto de 4xx (403, 404, 409, 422…) no cambia al repetir.
bool esErrorReintentable(int? statusCode) =>
    statusCode == null ||
    statusCode == 408 ||
    statusCode == 429 ||
    statusCode >= 500;

/// Mensaje entendible para una recolección rechazada de forma permanente.
String mensajeRechazo(int? statusCode, String detalleServidor) =>
    switch (statusCode) {
      403 =>
        'Esta recolección no corresponde a tu cuenta o a esa ruta, así que '
            'el servidor no la aceptó.',
      404 => 'La ruta o el punto ya no existe en el sistema.',
      409 => 'La ruta cambió de estado y ya no admite esta recolección.',
      422 => detalleServidor,
      _ => detalleServidor,
    };

final syncOutboxProvider = NotifierProvider<SyncOutboxService, SyncState>(
  SyncOutboxService.new,
);

/// Patrón outbox: las recolecciones se escriben primero en Drift
/// (`pending_collections`) con el id de quien las marcó y luego se envían a
/// `POST /api/v1/rutas/{ruta}/sincronizar-lote`.
///
/// * Solo se envían con el token de su dueño; la cola de otra cuenta queda
///   retenida hasta que esa cuenta vuelva a iniciar sesión.
/// * Errores de red, tiempo agotado y 5xx: se reintenta con espera creciente.
/// * 4xx no reintentables (403, 404, 409, 422…): pasan a "fallidas" para que
///   el chofer las vea y decida; no se reintentan solas.
/// * 401: se conserva todo (la sesión vuelve al login) y se retoma al entrar.
class SyncOutboxService extends Notifier<SyncState> {
  Timer? _timer;
  Future<bool>? _enCurso;

  @override
  SyncState build() {
    // Al cambiar de usuario la cola visible es la del nuevo usuario.
    final userId = ref.watch(authProvider.select((s) => s?.userId));
    _timer = Timer.periodic(intervaloReintentoSync, (_) {
      if (state.pendientes > 0) {
        unawaited(sincronizar(forzar: false));
      }
    });
    ref.onDispose(() => _timer?.cancel());
    unawaited(_cargar(userId));
    return const SyncState();
  }

  AppDatabase get _db => ref.read(appDatabaseProvider);

  int? get _userId => ref.read(authProvider)?.userId;

  Future<void> _cargar(int? userId) async {
    if (userId == null) {
      return;
    }
    await _db.adoptarHuerfanas(userId);
    await _refrescar(userId);
    if (ref.mounted && state.pendientes > 0) {
      // Abrir la app o iniciar sesión es buen momento para reintentar ya.
      unawaited(sincronizar());
    }
  }

  Future<void> _refrescar(int userId) async {
    final pendientes = (await _db.recoleccionesPendientes(userId: userId))
        .length;
    final fallidas = await _db.recoleccionesFallidas(userId: userId);
    final retenidas = await _db.recoleccionesDeOtros(userId);
    if (ref.mounted && _userId == userId) {
      state = state.copyWith(
        pendientes: pendientes,
        fallidas: fallidas,
        retenidas: retenidas,
      );
    }
  }

  /// Agrega una recolección del usuario actual a la cola (con UUID v4 nuevo)
  /// e intenta enviarla. Devuelve el `sync_uuid` generado.
  Future<String> encolar({
    required int rutaId,
    required int puntoId,
    required DateTime collectedAt,
    String? observaciones,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw const ApiException('Sin sesión: inicia sesión para registrar.');
    }
    final uuid = const Uuid().v4();
    await _db.encolarRecoleccion(
      PendingCollectionsOutboxCompanion.insert(
        syncUuid: uuid,
        rutaId: rutaId,
        puntoId: puntoId,
        collectedAt: collectedAt,
        observaciones: Value<String?>(observaciones),
        userId: Value<int>(userId),
      ),
    );
    await _refrescar(userId);
    unawaited(sincronizar());
    return uuid;
  }

  /// Agrega una carga de combustible a la misma cola (sin ruta ni punto; el
  /// servidor decide el camión) e intenta enviarla.
  Future<String> encolarCombustible({
    required String tipo,
    required double precioLitro,
    required int monto,
    required DateTime cargadaEn,
  }) async {
    final userId = _userId;
    if (userId == null) {
      throw const ApiException('Sin sesión: inicia sesión para registrar.');
    }
    final uuid = const Uuid().v4();
    await _db.encolarRecoleccion(
      PendingCollectionsOutboxCompanion.insert(
        syncUuid: uuid,
        rutaId: 0,
        puntoId: 0,
        collectedAt: cargadaEn,
        userId: Value<int>(userId),
        tipo: const Value<String>(tipoCombustible),
        datos: Value<String?>(
          jsonEncode(<String, Object?>{
            'sync_uuid': uuid,
            'tipo': tipo,
            'precio_litro': precioLitro,
            'monto': monto,
            'cargada_en': cargadaEn.toUtc().toIso8601String(),
          }),
        ),
      ),
    );
    await _refrescar(userId);
    unawaited(sincronizar());
    return uuid;
  }

  /// Quita una recolección fallida de la cola (el chofer la descarta).
  Future<void> descartar(String syncUuid) async {
    await _db.quitarRecolecciones(<String>[syncUuid]);
    final userId = _userId;
    if (userId != null) {
      await _refrescar(userId);
    }
  }

  /// Devuelve una fallida a la cola y la intenta de nuevo.
  Future<void> reintentarFallida(String syncUuid) async {
    await _db.reintentarFallida(syncUuid);
    final userId = _userId;
    if (userId != null) {
      await _refrescar(userId);
    }
    unawaited(sincronizar());
  }

  /// Vacía la cola del usuario hacia el backend. Devuelve `true` si no le
  /// quedan pendientes. Con [forzar] (por defecto) ignora la espera creciente;
  /// el temporizador automático la respeta. Si ya hay una sincronización en
  /// curso, espera esa misma.
  Future<bool> sincronizar({bool forzar = true}) =>
      _enCurso ??= _sincronizar(forzar).whenComplete(() {
        _enCurso = null;
      });

  Future<bool> _sincronizar(bool forzar) async {
    final userId = _userId;
    if (userId == null) {
      return false;
    }
    await _db.adoptarHuerfanas(userId);
    final ahora = DateTime.now();
    final pendientes = (await _db.recoleccionesPendientes(userId: userId))
        .where(
          (PendingCollection p) =>
              forzar ||
              p.proximoIntento == null ||
              !p.proximoIntento!.isAfter(ahora),
        )
        .toList();
    if (pendientes.isEmpty) {
      await _refrescar(userId);
      return state.pendientes == 0;
    }
    state = state.copyWith(sincronizando: true);

    // Un lote por ruta; cada carga de combustible va sola.
    final lotes = <String, List<PendingCollection>>{};
    for (final PendingCollection p in pendientes) {
      final clave = p.tipo == tipoCombustible ? p.syncUuid : 'ruta:${p.rutaId}';
      lotes.putIfAbsent(clave, () => <PendingCollection>[]).add(p);
    }

    String? error;
    final repo = ref.read(rutaChoferRepositoryProvider);
    final combustible = ref.read(combustibleRepositoryProvider);
    for (final List<PendingCollection> lote in lotes.values) {
      final uuids = lote.map((PendingCollection p) => p.syncUuid).toList();
      try {
        final primero = lote.first;
        if (primero.tipo == tipoCombustible) {
          await combustible.registrar(
            jsonDecode(primero.datos!) as Map<String, Object?>,
          );
        } else {
          await repo.sincronizarLote(primero.rutaId, lote);
        }
        await _db.quitarRecolecciones(uuids);
      } on ApiException catch (e) {
        if (e.statusCode == 401) {
          // Token vencido o revocado: no es culpa de la recolección. Se
          // conserva todo y se retoma cuando el chofer vuelva a entrar.
          error = 'La sesión expiró. Inicia sesión para enviar lo pendiente.';
          break;
        }
        error = await _registrarRechazo(lote, uuids, e);
      } on FormatException {
        // Respuesta no interpretable: se conserva la cola y se reintenta.
        error = 'Respuesta inesperada del servidor. Se reintentará.';
        await _registrarReintento(lote, uuids, error);
      }
    }

    if (!ref.mounted || _userId != userId) {
      return false;
    }
    await _refrescar(userId);
    if (!ref.mounted || _userId != userId) {
      return false;
    }
    state = state.copyWith(
      sincronizando: false,
      ultimaSincronizacion: error == null
          ? DateTime.now()
          : state.ultimaSincronizacion,
      ultimoError: error,
      limpiarError: error == null,
    );
    return state.pendientes == 0;
  }

  /// Clasifica el fallo: reintento con espera o rechazo permanente. Devuelve
  /// el texto para mostrar.
  Future<String> _registrarRechazo(
    List<PendingCollection> filas,
    List<String> uuids,
    ApiException e,
  ) async {
    if (e.statusCode == 403 && e.message.contains('desactivada')) {
      // Cuenta desactivada: no es un defecto de la recolección. Se conserva
      // hasta que la cuenta se reactive.
      const mensaje =
          'Tu cuenta está desactivada. Lo pendiente se enviará cuando se '
          'reactive.';
      await _registrarReintento(filas, uuids, mensaje);
      return mensaje;
    }
    if (!esErrorReintentable(e.statusCode)) {
      // El texto para recolecciones no aplica a otros registros.
      final mensaje = filas.first.tipo == tipoCombustible
          ? e.message
          : mensajeRechazo(e.statusCode, e.message);
      await _db.marcarFallidas(uuids, mensaje, codigo: e.statusCode);
      return 'Un registro no se pudo enviar: $mensaje';
    }
    final mensaje = e.statusCode == null
        ? 'Sin conexión. Se reintentará automáticamente.'
        : e.message;
    final intentos = filas
        .map((PendingCollection p) => p.intentos)
        .reduce((int a, int b) => a > b ? a : b);
    if (e.statusCode != null && intentos + 1 >= maxIntentosServidor) {
      final rendido =
          'El servidor no pudo procesarla tras varios intentos ($mensaje).';
      await _db.marcarFallidas(uuids, rendido, codigo: e.statusCode);
      return rendido;
    }
    await _registrarReintento(filas, uuids, mensaje);
    return mensaje;
  }

  Future<void> _registrarReintento(
    List<PendingCollection> filas,
    List<String> uuids,
    String mensaje,
  ) {
    final intentos =
        filas
            .map((PendingCollection p) => p.intentos)
            .reduce((int a, int b) => a > b ? a : b) +
        1;
    return _db.registrarFallo(
      uuids,
      mensaje,
      proximoIntento: DateTime.now().add(esperaReintento(intentos)),
    );
  }
}
