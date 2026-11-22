import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../choferes/domain/avatar_config.dart';

/// Persiste la personalización del avatar del chofer autenticado en el backend.
class ChoferAvatarRepository {
  const ChoferAvatarRepository(this._api);

  final ApiClient _api;

  Future<AvatarConfig> actualizar(AvatarConfig config) async {
    final json = await _api.send(
      'PUT',
      '/chofer/avatar',
      body: config.toJson(),
    ) as Map<String, dynamic>;
    return AvatarConfig.fromJson(json['data'] as Map<String, dynamic>?);
  }
}

final choferAvatarRepositoryProvider = Provider<ChoferAvatarRepository>(
  (Ref ref) => ChoferAvatarRepository(ref.watch(apiClientProvider)),
);
