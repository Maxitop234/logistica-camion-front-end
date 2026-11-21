import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../data/flota_repository.dart';
import '../domain/flota_en_vivo.dart';

/// Intervalo por defecto de polling del mapa de flota (≤ 15 s según SLA).
const Duration intervaloPollingFlota = Duration(seconds: 12);

final fleetMapPollingProvider =
    AsyncNotifierProvider.autoDispose<FleetMapPollingNotifier, FlotaEnVivo>(
      FleetMapPollingNotifier.new,
    );

/// Polling real del mapa de flota contra `GET /api/v1/gps/flota`.
///
/// El intervalo es configurable vía [intervaloPollingFlotaProvider] (`null` lo
/// desactiva en pruebas para evitar timers pendientes).
class FleetMapPollingNotifier extends AsyncNotifier<FlotaEnVivo> {
  Timer? _timer;
  int _consultas = 0;

  @override
  Future<FlotaEnVivo> build() async {
    _timer?.cancel();
    _consultas = 0;

    final intervalo = ref.watch(intervaloPollingFlotaProvider);
    if (intervalo != null) {
      _timer = Timer.periodic(intervalo, (_) => unawaited(actualizar()));
      ref.onDispose(() {
        _timer?.cancel();
        _timer = null;
      });
    }

    return _consultar();
  }

  Future<FlotaEnVivo> _consultar() async {
    try {
      final camiones = await ref.read(flotaRepositoryProvider).listarFlota();
      _consultas++;
      return FlotaEnVivo(
        camiones: camiones,
        actualizadoEn: DateTime.now(),
        consultas: _consultas,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _consultas++;
        return FlotaEnVivo(
          camiones: const <CamionEnMapa>[],
          actualizadoEn: DateTime.now(),
          consultas: _consultas,
        );
      }
      rethrow;
    }
  }

  /// Ejecuta una consulta inmediata al backend (botón Actualizar o polling).
  Future<void> actualizar() async {
    try {
      final foto = await _consultar();
      if (!ref.mounted) {
        return;
      }
      state = AsyncData<FlotaEnVivo>(foto);
    } on ApiException catch (e, st) {
      if (!ref.mounted) {
        return;
      }
      if (state.value == null) {
        state = AsyncError<FlotaEnVivo>(e, st);
      }
    }
  }
}
