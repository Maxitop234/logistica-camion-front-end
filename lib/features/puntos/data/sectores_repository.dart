import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/sector.dart';

/// Repositorio REST de los sectores de recolección (`/api/v1/sectores`).
class SectoresRepository {
  const SectoresRepository(this._api);

  final ApiClient _api;

  /// Sectores activos ordenados por nombre (los entrega así la API).
  Future<List<Sector>> listarActivos() async {
    final json = await _api.send('GET', '/sectores?activo=1');
    if (json is! Map<String, dynamic>) {
      return const <Sector>[];
    }
    final data = json['data'];
    if (data is! List<dynamic>) {
      return const <Sector>[];
    }
    return data
        .whereType<Map<String, dynamic>>()
        .where((Map<String, dynamic> e) => e['id'] is int)
        .map(Sector.fromJson)
        .where((Sector s) => s.activo)
        .toList();
  }
}

final sectoresRepositoryProvider = Provider<SectoresRepository>(
  (Ref ref) => SectoresRepository(ref.watch(apiClientProvider)),
);
