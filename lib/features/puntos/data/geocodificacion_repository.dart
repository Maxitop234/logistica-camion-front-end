import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/punto_reciclaje.dart';

/// Debounce obligatorio antes de consultar geocodificación inversa tras mover
/// o tocar el marcador en el mapa (evita llamadas excesivas a Nominatim).
const Duration debounceGeocodificacionDefecto = Duration(milliseconds: 800);

final debounceGeocodificacionProvider = Provider<Duration>(
  (Ref ref) => debounceGeocodificacionDefecto,
);

/// Repositorio de geocodificación inversa que consulta exclusivamente al
/// backend (`GET /api/v1/geocodificacion/inversa`), nunca a Nominatim directo.
class GeocodificacionRepository {
  const GeocodificacionRepository(this._api);

  final ApiClient _api;

  Future<ResultadoGeocodificacion> inversa(double lat, double lon) async {
    try {
      final latStr = lat.toStringAsFixed(6);
      final lonStr = lon.toStringAsFixed(6);
      final json = await _api.send(
        'GET',
        '/geocodificacion/inversa?lat=$latStr&lon=$lonStr',
      );
      if (json is! Map<String, dynamic>) {
        return const ResultadoGeocodificacion.vacio();
      }
      final data = json['data'];
      if (data is! Map<String, dynamic>) {
        return const ResultadoGeocodificacion.vacio();
      }
      return ResultadoGeocodificacion.fromJson(data);
    } on ApiException {
      return const ResultadoGeocodificacion.vacio();
    }
  }
}

final geocodificacionRepositoryProvider = Provider<GeocodificacionRepository>(
  (Ref ref) => GeocodificacionRepository(ref.watch(apiClientProvider)),
);
