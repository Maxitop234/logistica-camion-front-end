import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../driver/application/location_broadcaster_notifier.dart';
import '../../driver/application/ubicacion_prueba_notifier.dart';
import '../../rutas/domain/planta.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../domain/geo.dart';
import 'navegacion_notifier.dart';

/// Velocidades del simulador (múltiplos de la velocidad base).
const List<int> velocidadesSimulador = <int>[1, 5, 20];

/// Velocidad base de un camión urbano recolectando (km/h).
const double velocidadBaseKmh = 30;

/// Cada cuánto avanza el camión simulado.
final intervaloSimuladorProvider = Provider<Duration?>(
  (Ref ref) => const Duration(seconds: 1),
);

class SimuladorState {
  const SimuladorState({this.recorriendo = false, this.velocidad = 1});

  final bool recorriendo;
  final int velocidad;

  SimuladorState copyWith({bool? recorriendo, int? velocidad}) =>
      SimuladorState(
        recorriendo: recorriendo ?? this.recorriendo,
        velocidad: velocidad ?? this.velocidad,
      );
}

final simuladorUbicacionProvider =
    NotifierProvider<SimuladorUbicacionNotifier, SimuladorState>(
      SimuladorUbicacionNotifier.new,
    );

/// Solo modo demo: mueve el camión por la ruta enviando posiciones al backend
/// como si fueran GPS reales. Con `APP_DEMO_MODE=false` no hace nada.
class SimuladorUbicacionNotifier extends Notifier<SimuladorState> {
  Timer? _timer;

  @override
  SimuladorState build() {
    ref.onDispose(() => _timer?.cancel());
    return const SimuladorState();
  }

  /// Pone el camión en [punto] (fijar posición o forzar un desvío).
  Future<void> colocar(GeoPunto punto) async {
    if (!AppConfig.demoMode || !coordenadaValida(punto)) {
      return;
    }
    final prueba = ref.read(ubicacionPruebaProvider);
    final notifier = ref.read(ubicacionPruebaProvider.notifier);
    if (!prueba.usaPuntoMapa) {
      // Cambia de GPS real a ubicación de prueba: la transmisión se reinicia
      // y envía este punto.
      notifier.fijarPunto(punto);
      return;
    }
    notifier.moverPunto(punto);
    await ref
        .read(locationBroadcasterProvider.notifier)
        .emitirPosicionSimulada(punto);
  }

  Future<void> colocarEnPlanta() => colocar(plantaTerranova);

  void cambiarVelocidad(int velocidad) {
    if (velocidadesSimulador.contains(velocidad)) {
      state = state.copyWith(velocidad: velocidad);
    }
  }

  void alternarRecorrido() {
    if (!AppConfig.demoMode) {
      return;
    }
    if (state.recorriendo) {
      detener();
      return;
    }
    state = state.copyWith(recorriendo: true);
    final intervalo = ref.read(intervaloSimuladorProvider);
    if (intervalo != null) {
      _timer = Timer.periodic(intervalo, (_) => unawaited(avanzar(intervalo)));
    }
  }

  void detener() {
    _timer?.cancel();
    _timer = null;
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(recorriendo: false);
  }

  /// Un paso de simulación de duración [dt]: avanza por el tramo activo, salvo
  /// que el camión esté fuera de ruta (espera el recálculo), recalculando o ya
  /// en la parada (espera a que el chofer la marque).
  Future<void> avanzar(Duration dt) async {
    if (!AppConfig.demoMode || !state.recorriendo) {
      return;
    }
    final nav = ref.read(navegacionProvider);
    final tramo = nav.tramo;
    final pos = nav.posicion;
    if (pos == null) {
      return;
    }
    // Quieto (sin tramo, fuera de ruta, recalculando o ya en la parada): se
    // repite la posición para que la detección de desvío reciba lecturas.
    if (tramo == null || nav.fueraDeRuta || nav.cargando || nav.llegando) {
      await ref
          .read(locationBroadcasterProvider.notifier)
          .emitirPosicionSimulada(pos);
      return;
    }
    final metros =
        velocidadBaseKmh / 3.6 * state.velocidad * dt.inMilliseconds / 1000;
    final largo = tramo.largoGeometriaM;
    // Paso > 0 y finito: con un progreso o un largo inválido el camión no se
    // mueve (en vez de quedar en NaN o saltar).
    if (metros <= 0 ||
        !metros.isFinite ||
        !largo.isFinite ||
        !nav.progresoM.isFinite ||
        tramo.geometria.isEmpty) {
      return;
    }
    final destino = (nav.progresoM + metros).clamp(0.0, largo);
    final punto = puntoEn(tramo.geometria, tramo.acum, destino);
    if (!coordenadaValida(punto)) {
      return;
    }
    ref.read(ubicacionPruebaProvider.notifier).moverPunto(punto);
    await ref
        .read(locationBroadcasterProvider.notifier)
        .emitirPosicionSimulada(punto, velocidadKmh: velocidadBaseKmh);
  }
}
