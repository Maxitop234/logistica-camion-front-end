import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../driver/application/location_broadcaster_notifier.dart';
import '../../driver/application/ruta_activa_notifier.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../data/osrm_repository.dart';
import '../domain/geo.dart';
import '../domain/tramo_navegacion.dart';

/// Distancia a la ruta desde la cual se considera un desvío.
const double umbralDesvioM = 40;

/// Lecturas seguidas fuera de la ruta para confirmar el desvío.
const int lecturasParaDesvio = 2;

/// Separación mínima entre recálculos (respeta el servidor público de OSRM).
const Duration esperaRecalculo = Duration(seconds: 15);

/// Distancia a la parada para ofrecer marcarla como recolectada.
const double radioLlegadaM = 50;

/// Metros del tramo durante los cuales se ofrecen las alternativas.
const double metrosParaElegirAlternativa = 150;

/// Minutos estimados de maniobra en cada parada (igual que el backend).
const int minutosPorParada = 4;

/// Reloj inyectable (los tests fijan la hora para probar el límite de 15 s).
final relojNavegacionProvider = Provider<DateTime Function()>(
  (Ref ref) => DateTime.now,
);

/// Estado de la navegación hacia la próxima parada pendiente.
class NavegacionState {
  const NavegacionState({
    this.paradaId,
    this.tramo,
    this.alternativas = const <TramoNavegacion>[],
    this.alternativasConfirmadas = false,
    this.posicion,
    this.progresoM = 0,
    this.distanciaARutaM = 0,
    this.lecturasFuera = 0,
    this.cargando = false,
    this.error,
    this.ultimaConsulta,
    this.recalculos = 0,
    this.distanciaAParadaM,
    this.llegadaPospuesta = false,
    this.rumbo = 0,
  });

  final int? paradaId;
  final TramoNavegacion? tramo;
  final List<TramoNavegacion> alternativas;
  final bool alternativasConfirmadas;
  final GeoPunto? posicion;

  /// Metros recorridos sobre la geometría del tramo.
  final double progresoM;
  final double distanciaARutaM;
  final int lecturasFuera;
  final bool cargando;
  final String? error;
  final DateTime? ultimaConsulta;

  /// Cuántas veces se recalculó la ruta por desvío (útil para la interfaz y pruebas).
  final int recalculos;

  /// Distancia en línea recta a la parada (para detectar la llegada).
  final double? distanciaAParadaM;
  final bool llegadaPospuesta;

  /// Rumbo del camión en grados (0 = norte).
  final double rumbo;

  bool get fueraDeRuta => lecturasFuera > 0;

  bool get llegando =>
      distanciaAParadaM != null && distanciaAParadaM! <= radioLlegadaM;

  bool get mostrarAlternativas =>
      alternativas.length > 1 &&
      !alternativasConfirmadas &&
      progresoM < metrosParaElegirAlternativa;

  NavegacionState copyWith({
    int? paradaId,
    TramoNavegacion? tramo,
    List<TramoNavegacion>? alternativas,
    bool? alternativasConfirmadas,
    GeoPunto? posicion,
    double? progresoM,
    double? distanciaARutaM,
    int? lecturasFuera,
    bool? cargando,
    String? error,
    bool limpiarError = false,
    DateTime? ultimaConsulta,
    int? recalculos,
    double? distanciaAParadaM,
    bool? llegadaPospuesta,
    double? rumbo,
    bool limpiarTramo = false,
  }) => NavegacionState(
    paradaId: paradaId ?? this.paradaId,
    tramo: limpiarTramo ? null : (tramo ?? this.tramo),
    alternativas: alternativas ?? this.alternativas,
    alternativasConfirmadas:
        alternativasConfirmadas ?? this.alternativasConfirmadas,
    posicion: posicion ?? this.posicion,
    progresoM: progresoM ?? this.progresoM,
    distanciaARutaM: distanciaARutaM ?? this.distanciaARutaM,
    lecturasFuera: lecturasFuera ?? this.lecturasFuera,
    cargando: cargando ?? this.cargando,
    error: limpiarError ? null : (error ?? this.error),
    ultimaConsulta: ultimaConsulta ?? this.ultimaConsulta,
    recalculos: recalculos ?? this.recalculos,
    distanciaAParadaM: distanciaAParadaM ?? this.distanciaAParadaM,
    llegadaPospuesta: llegadaPospuesta ?? this.llegadaPospuesta,
    rumbo: rumbo ?? this.rumbo,
  );
}

final navegacionProvider =
    NotifierProvider.autoDispose<NavegacionNotifier, NavegacionState>(
      NavegacionNotifier.new,
    );

/// Guía al chofer hasta la próxima parada pendiente: pide la ruta por calle,
/// sigue su avance, detecta desvíos y la llegada.
class NavegacionNotifier extends Notifier<NavegacionState> {
  /// Último rumbo conocido del camión. Sobrevive al cambio de parada para que
  /// la ruta a la siguiente salga en el mismo sentido (sin media vuelta).
  double? _rumboConocido;

  @override
  NavegacionState build() {
    ref.listen<GeoPunto?>(
      locationBroadcasterProvider.select((TransmisionGps? t) => t?.posicion),
      (GeoPunto? _, GeoPunto? p) {
        if (p != null) {
          alRecibirPosicion(p);
        }
      },
    );
    ref.listen<int?>(
      rutaActivaProvider.select((AsyncValue<JornadaChofer> j) {
        final ruta = j.value?.ruta;
        return ruta?.estado == EstadoRuta.enCurso
            ? ruta?.siguienteParada?.id
            : null;
      }),
      (_, _) => _paradaCambio(),
    );
    final pos = ref.read(locationBroadcasterProvider)?.posicion;
    if (pos != null) {
      Future<void>.microtask(() {
        if (ref.mounted) {
          alRecibirPosicion(pos);
        }
      });
    }
    return const NavegacionState();
  }

  Parada? get _destino {
    final ruta = ref.read(rutaActivaProvider).value?.ruta;
    if (ruta == null || ruta.estado != EstadoRuta.enCurso) {
      return null;
    }
    return ruta.siguienteParada;
  }

  void _paradaCambio() {
    final pos = state.posicion;
    state = NavegacionState(
      posicion: pos,
      ultimaConsulta: state.ultimaConsulta,
      recalculos: state.recalculos,
    );
    if (pos != null) {
      alRecibirPosicion(pos);
    }
  }

  /// Procesa una lectura de posición (GPS real o simulada).
  void alRecibirPosicion(GeoPunto p) {
    final destino = _destino;
    if (destino == null) {
      state = state.copyWith(posicion: p);
      return;
    }
    final aParada = distanciaM(p, destino.ubicacion);
    final tramo = state.tramo;
    if (tramo == null || state.paradaId != destino.id) {
      final previa = state.posicion;
      if (previa != null && distanciaM(previa, p) > 3) {
        _rumboConocido = rumboGrados(previa, p);
      }
      state = state.copyWith(
        posicion: p,
        paradaId: destino.id,
        distanciaAParadaM: aParada,
      );
      if (!state.cargando) {
        unawaited(_solicitar(p, destino, recalculo: false));
      }
      return;
    }

    final proy = proyectar(tramo.geometria, tramo.acum, p);
    final fuera = proy.distanciaM > umbralDesvioM && aParada > radioLlegadaM;
    final lecturas = fuera ? state.lecturasFuera + 1 : 0;
    double? calculado;
    if (!fuera && proy.indice < tramo.geometria.length - 1) {
      calculado = rumboGrados(
        tramo.geometria[proy.indice],
        tramo.geometria[proy.indice + 1],
      );
    } else if (state.posicion != null && distanciaM(state.posicion!, p) > 3) {
      calculado = rumboGrados(state.posicion!, p);
    }
    _rumboConocido = calculado ?? _rumboConocido;
    final rumbo = calculado ?? state.rumbo;
    state = state.copyWith(
      posicion: p,
      progresoM: fuera ? state.progresoM : proy.progresoM,
      distanciaARutaM: proy.distanciaM,
      lecturasFuera: lecturas,
      distanciaAParadaM: aParada,
      rumbo: rumbo,
    );
    if (lecturas >= lecturasParaDesvio && !state.cargando) {
      final ultima = state.ultimaConsulta;
      final ahora = ref.read(relojNavegacionProvider)();
      if (ultima == null || ahora.difference(ultima) >= esperaRecalculo) {
        unawaited(_solicitar(p, destino, recalculo: true));
      }
    }
  }

  /// Reintenta la consulta de ruta (botón "Reintentar" tras un error).
  Future<void> reintentar() async {
    final destino = _destino;
    final pos = state.posicion;
    if (destino == null || pos == null || state.cargando) {
      return;
    }
    await _solicitar(pos, destino, recalculo: false);
  }

  Future<void> _solicitar(
    GeoPunto origen,
    Parada destino, {
    required bool recalculo,
  }) async {
    state = state.copyWith(
      cargando: true,
      limpiarError: true,
      ultimaConsulta: ref.read(relojNavegacionProvider)(),
    );
    try {
      final tramos = await ref
          .read(osrmRepositoryProvider)
          .rutaHacia(origen, destino.ubicacion, rumboSalida: _rumboConocido);
      if (!ref.mounted || _destino?.id != destino.id) {
        return;
      }
      state = state.copyWith(
        paradaId: destino.id,
        tramo: tramos.first,
        alternativas: tramos,
        // Tras un desvío no se vuelve a ofrecer elegir: se sigue la más rápida.
        alternativasConfirmadas: recalculo,
        progresoM: 0,
        distanciaARutaM: 0,
        lecturasFuera: 0,
        cargando: false,
        recalculos: recalculo ? state.recalculos + 1 : state.recalculos,
      );
    } on NavegacionException catch (e) {
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(cargando: false, error: e.message);
    }
  }

  /// El chofer elige otra de las alternativas ofrecidas al inicio del tramo.
  void elegirAlternativa(int indice) {
    if (indice < 0 || indice >= state.alternativas.length) {
      return;
    }
    final t = state.alternativas[indice];
    final pos = state.posicion;
    state = state.copyWith(
      tramo: t,
      alternativasConfirmadas: true,
      progresoM: pos == null
          ? 0
          : proyectar(t.geometria, t.acum, pos).progresoM,
      lecturasFuera: 0,
    );
  }

  /// "Aún no": oculta la tarjeta de llegada y deja un botón discreto.
  void posponerLlegada() => state = state.copyWith(llegadaPospuesta: true);

  /// Marca la parada como recolectada y pasa a la siguiente.
  Future<void> marcarRecolectadaYSeguir() async {
    final destino = _destino;
    if (destino == null) {
      return;
    }
    await ref.read(rutaActivaProvider.notifier).marcarRecolectada(destino);
  }
}
