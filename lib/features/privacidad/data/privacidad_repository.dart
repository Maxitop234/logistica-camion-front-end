import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/aviso_privacidad.dart';

/// Endpoints de privacidad (Ley 21.719): aviso, acuse, descarga de los datos
/// del chofer y anonimización por el administrador.
class PrivacidadRepository {
  const PrivacidadRepository(this._api);

  final ApiClient _api;

  Future<AvisoPrivacidad> obtenerAviso() async {
    final json = await _api.send('GET', '/auth/aviso-privacidad');
    return AvisoPrivacidad.fromJson(json! as Map<String, dynamic>);
  }

  Future<void> acusarRecibo(String version) => _api.send(
    'POST',
    '/auth/aviso-privacidad/acuse',
    body: <String, Object?>{'version': version},
  );

  /// Todos los datos del chofer autenticado en JSON (acceso y portabilidad).
  Future<ArchivoDescargado> descargarMisDatos() =>
      _api.download('/chofer/mis-datos');

  /// Irreversible: suprime los datos personales de un chofer desactivado.
  Future<void> anonimizarChofer(int choferId, {required String motivo}) =>
      _api.send(
        'POST',
        '/choferes/$choferId/anonimizar',
        body: <String, Object?>{'motivo': motivo, 'confirmacion': 'ANONIMIZAR'},
      );
}

final privacidadRepositoryProvider = Provider<PrivacidadRepository>(
  (Ref ref) => PrivacidadRepository(ref.watch(apiClientProvider)),
);

final avisoPrivacidadProvider = FutureProvider.autoDispose<AvisoPrivacidad>(
  (Ref ref) => ref.watch(privacidadRepositoryProvider).obtenerAviso(),
);
