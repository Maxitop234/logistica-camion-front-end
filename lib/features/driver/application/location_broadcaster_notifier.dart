import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../rutas/domain/ruta_activa.dart';
import 'ruta_activa_notifier.dart';

/// Intervalo de envío de la posición (12–15 s según el SLA).
const Duration intervaloGps = Duration(seconds: 13);

/// Último "envío" de posición del camión.
class TransmisionGps {
  const TransmisionGps({
    required this.posicion,
    required this.velocidadKmh,
    required this.envios,
    required this.ultimoEnvio,
  });

  final GeoPunto posicion;
  final double velocidadKmh;
  final int envios;
  final DateTime ultimoEnvio;
}

final locationBroadcasterProvider =
    NotifierProvider<LocationBroadcasterNotifier, TransmisionGps?>(
      LocationBroadcasterNotifier.new,
    );

/// Transmisión GPS del chofer **simulada** (solo representación visual).
///
/// Mientras la ruta está `en_curso` genera cada [intervaloGps] una posición
/// interpolada entre la última parada atendida y la siguiente. No usa
/// `geolocator` ni llama a `POST /api/v1/gps/ping`: eso se conectará cuando la
/// app se pruebe con el GPS del teléfono. Es `null` si no hay ruta en curso.
class LocationBroadcasterNotifier extends Notifier<TransmisionGps?> {
  Timer? _timer;
  var _avance = 0.0;

  @override
  TransmisionGps? build() {
    final enCurso = ref.watch(
      rutaActivaProvider.select(
        (AsyncValue<JornadaChofer> j) =>
            j.value?.ruta?.estado == EstadoRuta.enCurso,
      ),
    );
    if (!enCurso) {
      return null;
    }
    _avance = 0;
    _timer = Timer.periodic(intervaloGps, (_) => _emitir());
    ref.onDispose(() => _timer?.cancel());
    return _calcular(envios: 1);
  }

  void _emitir() {
    _avance = (_avance + 0.2).clamp(0, 0.9);
    state = _calcular(envios: (state?.envios ?? 0) + 1);
  }

  TransmisionGps? _calcular({required int envios}) {
    final ruta = ref.read(rutaActivaProvider).value?.ruta;
    if (ruta == null || ruta.paradas.isEmpty) {
      return null;
    }
    final siguiente = ruta.siguienteParada;
    final atendidas = ruta.paradas.where((Parada p) => p.recolectada);
    final desde = atendidas.isEmpty
        ? ruta.paradas.first.ubicacion
        : atendidas.last.ubicacion;
    final hasta = siguiente?.ubicacion ?? desde;
    return TransmisionGps(
      posicion: GeoPunto(
        desde.latitud + (hasta.latitud - desde.latitud) * _avance,
        desde.longitud + (hasta.longitud - desde.longitud) * _avance,
      ),
      velocidadKmh: siguiente == null ? 0 : 22 + (envios % 4) * 6,
      envios: envios,
      ultimoEnvio: DateTime.now(),
    );
  }

  /// Reinicia la interpolación al llegar a una parada.
  void llegoAParada() {
    _avance = 0;
    state = _calcular(envios: (state?.envios ?? 0) + 1);
  }
}
