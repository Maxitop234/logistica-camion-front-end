import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/camion.dart';

class CamionesRepository {
  const CamionesRepository(this._api);

  final ApiClient _api;

  Future<List<Camion>> listar() async {
    final json = await _api.send('GET', '/camiones') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .map((Object? e) => Camion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> crear(Map<String, Object?> datos) =>
      _api.send('POST', '/camiones', body: datos);

  Future<void> actualizar(int id, Map<String, Object?> datos) =>
      _api.send('PUT', '/camiones/$id', body: datos);

  Future<void> actualizarEnMasa(List<int> ids, Map<String, Object?> datos) =>
      _api.send(
        'PATCH',
        '/camiones/masivo',
        body: <String, Object?>{'camion_ids': ids, ...datos},
      );

  /// Desactiva el camión (baja lógica en el backend). El [motivo] viaja en el
  /// cuerpo; el backend actual lo ignora y su lógica no cambia.
  Future<void> desactivar(int id, {required String motivo}) => _api.send(
    'DELETE',
    '/camiones/$id',
    body: <String, Object?>{'motivo': motivo},
  );
}

final camionesRepositoryProvider = Provider<CamionesRepository>(
  (Ref ref) => CamionesRepository(ref.watch(apiClientProvider)),
);
