import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/chofer.dart';

class ChoferesRepository {
  const ChoferesRepository(this._api);

  final ApiClient _api;

  Future<List<Chofer>> listar() async {
    final json = await _api.send('GET', '/choferes') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .map((Object? e) => Chofer.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> crear(Map<String, Object?> datos) =>
      _api.send('POST', '/choferes', body: datos);

  Future<void> actualizar(int id, Map<String, Object?> datos) =>
      _api.send('PUT', '/choferes/$id', body: datos);

  /// Desactiva la cuenta del chofer (`is_active = false`).
  Future<void> desactivar(int id) => _api.send('DELETE', '/choferes/$id');
}

final choferesRepositoryProvider = Provider<ChoferesRepository>(
  (Ref ref) => ChoferesRepository(ref.watch(apiClientProvider)),
);
