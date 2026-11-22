import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/desvio.dart';

/// Desvíos de ruta y reporte de calles problemáticas.
class DesviosRepository {
  const DesviosRepository(this._api);

  final ApiClient _api;

  List<T> _lista<T>(Object? json, T Function(Map<String, dynamic>) convertir) {
    final data = json is Map<String, dynamic> ? json['data'] : null;
    final r = <T>[];
    if (data is List<dynamic>) {
      for (final Object? e in data) {
        if (e is Map<String, dynamic> &&
            (e.containsKey('inicio_en') || e.containsKey('clave_tramo'))) {
          r.add(convertir(e));
        }
      }
    }
    return r;
  }

  /// Desvíos de una ruta (administrador).
  Future<List<DesvioRuta>> deRuta(int rutaId) async => _lista(
    await _api.send('GET', '/rutas/$rutaId/desvios'),
    DesvioRuta.fromJson,
  );

  /// Desvíos del chofer autenticado pendientes de revisión.
  Future<List<DesvioRuta>> pendientesDelChofer() async =>
      _lista(await _api.send('GET', '/chofer/desvios'), DesvioRuta.fromJson);

  /// Envía el motivo (opcional) o marca el desvío como omitido.
  Future<void> registrarMotivo(
    int desvioId, {
    MotivoDesvio? motivo,
    String? texto,
    bool omitir = false,
  }) async {
    await _api.send(
      'PUT',
      '/chofer/desvios/$desvioId/motivo',
      body: <String, Object?>{
        'motivo_codigo': ?motivo?.codigo,
        if (texto != null && texto.trim().isNotEmpty)
          'motivo_texto': texto.trim(),
        if (omitir) 'omitir': true,
      },
    );
  }

  /// Reporte de calles problemáticas (administrador).
  Future<List<CalleProblematica>> callesProblematicas({
    int? umbral,
  }) async => _lista(
    await _api.send(
      'GET',
      '/desvios/calles-problematicas${umbral == null ? '' : '?umbral=$umbral'}',
    ),
    CalleProblematica.fromJson,
  );
}

final desviosRepositoryProvider = Provider<DesviosRepository>(
  (Ref ref) => DesviosRepository(ref.watch(apiClientProvider)),
);
