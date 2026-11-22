import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/dispositivo.dart';

class DispositivosRepository {
  const DispositivosRepository(this._api);

  final ApiClient _api;

  Future<List<Dispositivo>> listar() async {
    final json =
        await _api.send('GET', '/dispositivos') as Map<String, dynamic>;
    return (json['data'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(Dispositivo.fromJson)
        .toList();
  }

  Future<Dispositivo> detalle(int id) async =>
      _desdeRespuesta(await _api.send('GET', '/dispositivos/$id'));

  Future<Dispositivo> actualizar(int id, Map<String, Object?> datos) async =>
      _desdeRespuesta(
        await _api.send('PATCH', '/dispositivos/$id', body: datos),
      );

  /// Aprueba un sensor anunciado. [punto] crea el punto ahí mismo; si no, se
  /// usa [puntoId].
  Future<Dispositivo> aprobar({
    required String codigoHardware,
    required String codigoVinculacion,
    int? puntoId,
    Map<String, Object?>? punto,
  }) async => _desdeRespuesta(
    await _api.send(
      'POST',
      '/dispositivos/aprobar',
      body: <String, Object?>{
        'codigo_hardware': codigoHardware,
        'codigo_vinculacion': codigoVinculacion,
        'punto_id': ?puntoId,
        'punto': ?punto,
      },
    ),
  );

  Future<Dispositivo> accion(
    int id,
    String accion, {
    Map<String, Object?>? cuerpo,
  }) async => _desdeRespuesta(
    await _api.send('POST', '/dispositivos/$id/$accion', body: cuerpo),
  );

  /// Solo demo: completa las lecturas que los sensores simulados no enviaron.
  Future<int> completarSimulador() async {
    final json = await _api.send(
      'POST',
      '/dispositivos/simulador/completar',
    ) as Map<String, dynamic>;
    final data =
        json['data'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return (data['lecturas'] as num?)?.toInt() ?? 0;
  }

  Dispositivo _desdeRespuesta(Object? json) => Dispositivo.fromJson(
    (json! as Map<String, dynamic>)['data'] as Map<String, dynamic>,
  );
}

final dispositivosRepositoryProvider = Provider<DispositivosRepository>(
  (Ref ref) => DispositivosRepository(ref.watch(apiClientProvider)),
);
