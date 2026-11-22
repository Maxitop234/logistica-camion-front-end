import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/administrador.dart';

/// `/administradores` (solo ambiente real). Cada acción sobre otra cuenta
/// confirma con la contraseña de quien la ejecuta.
class AdministradoresRepository {
  const AdministradoresRepository(this._api);

  final ApiClient _api;

  Future<List<Administrador>> listar() async {
    final json =
        await _api.send('GET', '/administradores') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .map((Object? e) => Administrador.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Crea un administrador y devuelve su contraseña temporal (única vez).
  Future<String> crear({
    required String nombre,
    required String email,
    String? cargo,
    required String passwordPropia,
  }) async {
    final json = await _api.send(
      'POST',
      '/administradores',
      body: <String, Object?>{
        'nombre': nombre,
        'email': email,
        'cargo': cargo,
        'password_actual': passwordPropia,
      },
    ) as Map<String, dynamic>;
    return json['password'] as String;
  }

  Future<String> restablecerPassword(int id, String passwordPropia) async {
    final json = await _api.send(
      'POST',
      '/administradores/$id/restablecer-password',
      body: <String, Object?>{'password_actual': passwordPropia},
    ) as Map<String, dynamic>;
    return json['password'] as String;
  }

  Future<void> desactivar(int id, String passwordPropia) => _api.send(
    'POST',
    '/administradores/$id/desactivar',
    body: <String, Object?>{'password_actual': passwordPropia},
  );

  Future<void> reactivar(int id, String passwordPropia) => _api.send(
    'POST',
    '/administradores/$id/reactivar',
    body: <String, Object?>{'password_actual': passwordPropia},
  );

  Future<void> quitarDosPasos(int id, String passwordPropia) => _api.send(
    'DELETE',
    '/administradores/$id/dos-pasos',
    body: <String, Object?>{'password_actual': passwordPropia},
  );
}

final administradoresRepositoryProvider = Provider<AdministradoresRepository>(
  (Ref ref) => AdministradoresRepository(ref.watch(apiClientProvider)),
);

final administradoresProvider =
    AsyncNotifierProvider.autoDispose<
      AdministradoresNotifier,
      List<Administrador>
    >(AdministradoresNotifier.new);

class AdministradoresNotifier extends AsyncNotifier<List<Administrador>> {
  @override
  Future<List<Administrador>> build() =>
      ref.watch(administradoresRepositoryProvider).listar();

  Future<void> refrescar() async {
    ref.invalidateSelf();
    await future;
  }
}
