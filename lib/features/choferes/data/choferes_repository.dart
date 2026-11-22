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

  /// Desactiva la cuenta del chofer (`is_active = false`) guardando [motivo].
  Future<void> desactivar(int id, {required String motivo}) => _api.send(
    'DELETE',
    '/choferes/$id',
    body: <String, Object?>{'motivo': motivo},
  );

  /// Restablece la contraseña: devuelve la temporal, que solo se muestra una
  /// vez; el backend cierra las sesiones del chofer y exige cambiarla.
  Future<String> restablecerPassword(int id) async {
    final json = await _api.send(
      'POST',
      '/choferes/$id/restablecer-password',
    ) as Map<String, dynamic>;
    return json['password'] as String;
  }

  /// Reactiva manualmente la cuenta del chofer (`is_active = true`).
  Future<void> reactivar(int id) =>
      _api.send('POST', '/choferes/$id/reactivar');
}

final choferesRepositoryProvider = Provider<ChoferesRepository>(
  (Ref ref) => ChoferesRepository(ref.watch(apiClientProvider)),
);
