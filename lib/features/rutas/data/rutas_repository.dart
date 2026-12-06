import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/planta.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';

/// Resultado de una consulta al backend.
class ConOrigen<T> {
  const ConOrigen(this.datos);

  final T datos;
}

/// `true` si el error indica que el backend no expone el endpoint.
bool endpointNoImplementado(ApiException e) => e.statusCode == 404;

/// Planificación de rutas del administrador (`/api/v1/rutas`).
class RutasRepository {
  RutasRepository(this._api);

  final ApiClient _api;

  /// Rutas en los [estados] dados (todos si está vacío), de cualquier fecha
  /// salvo que se indique [fecha], de la más reciente a la más antigua y
  /// hasta [limite]. Cada ruta trae sus paradas ordenadas.
  Future<ConOrigen<List<RutaActiva>>> listar({
    DateTime? fecha,
    List<EstadoRuta> estados = const <EstadoRuta>[],
    int? limite,
  }) async {
    final query = Uri(
      queryParameters: <String, String>{
        if (fecha != null) 'fecha_programada': fechaApi(fecha),
        if (estados.isNotEmpty)
          'estado': estados.map((EstadoRuta e) => e.api).join(','),
        if (limite != null) 'limite': '$limite',
      },
    ).query;
    final json = await _api.send('GET', '/rutas?$query');
    final data = (json as Map<String, dynamic>)['data'] as List<dynamic>;
    return ConOrigen<List<RutaActiva>>(
      data
          .map((Object? e) => RutaActiva.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  /// Cancela una ruta planificada o en curso (administrador). Lanza
  /// `ApiException` (409 si ya está completada o cancelada).
  Future<RutaActiva> cancelar(int rutaId, String motivo) async {
    final json = await _api.send(
      'POST',
      '/rutas/$rutaId/cancelar',
      body: <String, Object?>{'motivo': motivo},
    );
    return RutaActiva.fromJson(
      (json as Map<String, dynamic>)['data'] as Map<String, dynamic>,
    );
  }

  /// Fija a mano el origen de una ruta pendiente de ubicación y la calcula.
  Future<void> elegirOrigen(int rutaId, GeoPunto origen) => _api.send(
    'POST',
    '/rutas/$rutaId/origen',
    body: <String, Object?>{
      'latitud': origen.latitud,
      'longitud': origen.longitud,
    },
  );

  /// Ejecuta el motor de optimización del backend (puntos `alto` y `lleno`).
  /// Sin origen en el [trayecto] el backend parte del GPS reciente del chofer
  /// o deja la ruta pendiente de ubicación.
  Future<ConOrigen<RutaActiva>> generar({
    required int camionId,
    required int choferId,
    required DateTime fecha,
    Trayecto trayecto = const Trayecto(),
    int? cantidad,
    Criterio? criterio,
    bool manual = false,
    List<int>? puntoIds,
  }) async {
    final json = await _api.send(
      'POST',
      '/rutas/generar',
      body: <String, Object?>{
        'camion_id': camionId,
        'chofer_id': choferId,
        'fecha_programada': fechaApi(fecha),
        'cantidad': ?cantidad,
        'criterio': ?criterio?.name,
        if (manual) 'manual': true,
        'punto_ids': ?puntoIds,
        ...trayecto.toJson(),
      },
    );
    return ConOrigen<RutaActiva>(
      RutaActiva.fromJson(
        (json as Map<String, dynamic>)['data'] as Map<String, dynamic>,
      ),
    );
  }
}

final rutasRepositoryProvider = Provider<RutasRepository>(
  (Ref ref) => RutasRepository(ref.watch(apiClientProvider)),
);
