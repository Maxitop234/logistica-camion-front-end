import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Endpoints del ciclo de vida de la ruta del chofer.
class RutaChoferRepository {
  const RutaChoferRepository(this._api);

  final ApiClient _api;

  /// Ruta asignada para hoy, o null si no hay (`404` o `data: null`).
  Future<RutaActiva?> rutaActiva() async => (await consultar()).ruta;

  /// Ruta activa y, si no hay, el aviso de la última ruta cancelada por el
  /// administrador (vigente 24 h).
  Future<({RutaActiva? ruta, RutaCancelada? cancelada})> consultar() async {
    final Object? json;
    try {
      json = await _api.send('GET', '/chofer/ruta-activa');
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return (ruta: null, cancelada: null);
      }
      rethrow;
    }
    if (json is! Map<String, dynamic>) {
      return (ruta: null, cancelada: null);
    }
    final data = json['data'];
    final cancelada = json['cancelada'];
    return (
      ruta: data is Map<String, dynamic> ? RutaActiva.fromJson(data) : null,
      cancelada: cancelada is Map<String, dynamic>
          ? RutaCancelada.fromJson(cancelada)
          : null,
    );
  }

  /// Inicia la ruta. El servidor decide aquí el orden de visita: primero la
  /// parada más cercana a [posicion] (o, sin ella, a la última posición GPS
  /// conocida del chofer o a la planta) y luego por cercanía. Devuelve la ruta
  /// con ese orden, o null si la respuesta no la trae.
  Future<RutaActiva?> iniciar(int rutaId, {GeoPunto? posicion}) async {
    final json = await _api.send(
      'POST',
      '/rutas/$rutaId/iniciar',
      body: posicion == null
          ? null
          : <String, Object?>{
              'latitud': posicion.latitud,
              'longitud': posicion.longitud,
            },
    );
    final data = json is Map<String, dynamic> ? json['data'] : null;
    return data is Map<String, dynamic> ? RutaActiva.fromJson(data) : null;
  }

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
