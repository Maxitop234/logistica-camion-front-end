import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';

/// Datos para activar la verificación en dos pasos (se muestran una vez).
class ActivacionDosPasos {
  const ActivacionDosPasos({required this.secreto, required this.urlOtpauth});

  final String secreto;
  final String urlOtpauth;
}

/// Seguridad de la cuenta propia: contraseña y verificación en dos pasos.
class CuentaRepository {
  const CuentaRepository(this._api);

  final ApiClient _api;

  Future<void> cambiarPassword({
    required String actual,
    required String nueva,
    required String confirmacion,
  }) => _api.send(
    'POST',
    '/auth/password',
    body: <String, Object?>{
      'password_actual': actual,
      'password': nueva,
      'password_confirmation': confirmacion,
    },
  );

  Future<ActivacionDosPasos> iniciarDosPasos() async {
    final json = await _api.send(
      'POST',
      '/auth/dos-pasos/iniciar',
    ) as Map<String, dynamic>;
    return ActivacionDosPasos(
      secreto: json['secreto'] as String,
      urlOtpauth: json['url_otpauth'] as String,
    );
  }

  /// Confirma el primer código y devuelve los códigos de recuperación.
  Future<List<String>> confirmarDosPasos(String codigo) async {
    final json = await _api.send(
      'POST',
      '/auth/dos-pasos/confirmar',
      body: <String, Object?>{'codigo': codigo},
    ) as Map<String, dynamic>;
    return (json['codigos_recuperacion'] as List<dynamic>).cast<String>();
  }

  Future<void> desactivarDosPasos(String password) => _api.send(
    'DELETE',
    '/auth/dos-pasos',
    body: <String, Object?>{'password_actual': password},
  );
}

final cuentaRepositoryProvider = Provider<CuentaRepository>(
  (Ref ref) => CuentaRepository(ref.watch(apiClientProvider)),
);
