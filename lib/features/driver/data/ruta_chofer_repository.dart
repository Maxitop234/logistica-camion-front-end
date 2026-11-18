import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Endpoints del ciclo de vida de la ruta del chofer.
class RutaChoferRepository {
  const RutaChoferRepository(this._api);

  final ApiClient _api;

  /// Ruta asignada para hoy, o null si no hay (`404` o `data: null`).
  Future<RutaActiva?> rutaActiva() async {
    final Object? json;
    try {
      json = await _api.send('GET', '/chofer/ruta-activa');
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return null;
      }
      rethrow;
    }
    final data = json is Map<String, dynamic> ? json['data'] : null;
    return data is Map<String, dynamic> ? RutaActiva.fromJson(data) : null;
  }

  Future<void> iniciar(int rutaId) =>
      _api.send('POST', '/rutas/$rutaId/iniciar');

  Future<void> finalizar(int rutaId) =>
      _api.send('POST', '/rutas/$rutaId/finalizar');

  /// Envía en una sola petición las recolecciones acumuladas en la cola
  /// offline. El backend es idempotente por `sync_uuid`.
  Future<void> sincronizarLote(int rutaId, List<PendingCollection> lote) =>
      _api.send(
        'POST',
        '/rutas/$rutaId/sincronizar-lote',
        body: <String, Object?>{
          'recolecciones': <Map<String, Object?>>[
            for (final PendingCollection r in lote)
              <String, Object?>{
                'punto_id': r.puntoId,
                'sync_uuid': r.syncUuid,
                'hora_real_recoleccion': r.collectedAt
                    .toUtc()
                    .toIso8601String(),
                'observaciones': r.observaciones,
              },
          ],
        },
      );
}

final rutaChoferRepositoryProvider = Provider<RutaChoferRepository>(
  (Ref ref) => RutaChoferRepository(ref.watch(apiClientProvider)),
);
