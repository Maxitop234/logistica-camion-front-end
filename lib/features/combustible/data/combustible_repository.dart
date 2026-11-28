import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/carga_combustible.dart';

class CombustibleRepository {
  const CombustibleRepository(this._api);

  final ApiClient _api;

  Future<void> registrar(Map<String, Object?> datos) =>
      _api.send('POST', '/chofer/cargas-combustible', body: datos);

  Future<List<CargaCombustible>> porCamion(int camionId) async {
    final json = await _api.send(
      'GET',
      '/camiones/$camionId/cargas-combustible',
    ) as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .map(
          (Object? e) => CargaCombustible.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}

final combustibleRepositoryProvider = Provider<CombustibleRepository>(
  (Ref ref) => CombustibleRepository(ref.watch(apiClientProvider)),
);
