import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/flota_en_vivo.dart';

/// Repositorio REST para la flota GPS en vivo y trazas de rutas del admin.
class FlotaRepository {
  const FlotaRepository(this._api);

  final ApiClient _api;

  Future<List<CamionEnMapa>> listarFlota() async {
    final json = await _api.send('GET', '/gps/flota');
    if (json is! Map<String, dynamic>) {
      return const <CamionEnMapa>[];
    }
    final data = json['data'];
    if (data is! List<dynamic>) {
      return const <CamionEnMapa>[];
    }
    return data
        .whereType<Map<String, dynamic>>()
        .where(
          (Map<String, dynamic> e) => e['id'] is int && e['patente'] is String,
        )
        .map(CamionEnMapa.fromJson)
        .toList();
  }

  Future<TrazaRuta> obtenerTraza(int rutaId) async {
    final json =
        await _api.send('GET', '/rutas/$rutaId/traza') as Map<String, dynamic>;
    return TrazaRuta.fromJson(json['data'] as Map<String, dynamic>);
  }
}

final flotaRepositoryProvider = Provider<FlotaRepository>(
  (Ref ref) => FlotaRepository(ref.watch(apiClientProvider)),
);
