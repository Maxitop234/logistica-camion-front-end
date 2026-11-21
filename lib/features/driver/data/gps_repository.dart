import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

/// Ping GPS listo para enviarse a `POST /api/v1/gps/ping`.
class GpsPingPayload {
  const GpsPingPayload({
    required this.pingUuid,
    required this.rutaId,
    required this.latitud,
    required this.longitud,
    required this.velocidadKmh,
    this.precisionM,
    required this.capturadoEn,
    this.simulado = false,
  });

  final String pingUuid;
  final int rutaId;
  final double latitud;
  final double longitud;
  final double velocidadKmh;
  final double? precisionM;
  final DateTime capturadoEn;
  final bool simulado;

  Map<String, Object?> toJson() => <String, Object?>{
    'ping_uuid': pingUuid,
    'ruta_id': rutaId,
    'latitud': latitud,
    'longitud': longitud,
    'velocidad_kmh': double.parse(velocidadKmh.toStringAsFixed(2)),
    if (precisionM != null)
      'precision_m': double.parse(precisionM!.toStringAsFixed(2)),
    'capturado_en': capturadoEn.toUtc().toIso8601String(),
    if (simulado) 'simulado': true,
  };
}

/// Repositorio REST para envío de telemetría GPS del chofer.
class GpsRepository {
  const GpsRepository(this._api);

  final ApiClient _api;

  Future<void> enviarPings(List<GpsPingPayload> pings) async {
    if (pings.isEmpty) {
      return;
    }
    if (pings.length == 1) {
      await _api.send('POST', '/gps/ping', body: pings.first.toJson());
      return;
    }
    await _api.send(
      'POST',
      '/gps/ping',
      body: <String, Object?>{
        'pings': <Map<String, Object?>>[
          for (final GpsPingPayload p in pings) p.toJson(),
        ],
      },
    );
  }
}

final gpsRepositoryProvider = Provider<GpsRepository>(
  (Ref ref) => GpsRepository(ref.watch(apiClientProvider)),
);
