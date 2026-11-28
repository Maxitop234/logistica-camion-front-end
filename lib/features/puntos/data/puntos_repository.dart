import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/accion_masiva.dart';
import '../domain/punto_reciclaje.dart';

/// Repositorio REST para puntos de reciclaje, configuración IoT y propuestas.
class PuntosRepository {
  const PuntosRepository(this._api);

  final ApiClient _api;

  Future<List<PuntoReciclaje>> listarAdmin() => _listar('/puntos');

  Future<List<PuntoReciclaje>> listarChofer() => _listar('/chofer/puntos');

  Future<List<PuntoReciclaje>> _listar(String ruta) async {
    final json = await _api.send('GET', ruta);
    if (json is! Map<String, dynamic>) {
      return const <PuntoReciclaje>[];
    }
    final data = json['data'];
    if (data is! List<dynamic>) {
      return const <PuntoReciclaje>[];
    }
    return data
        .whereType<Map<String, dynamic>>()
        .where(
          (Map<String, dynamic> e) => e['id'] is int && e['latitud'] is num,
        )
        .map(PuntoReciclaje.fromJson)
        .toList();
  }

  Future<PuntoReciclaje> detalle(int id) async {
    final json = await _api.send('GET', '/puntos/$id') as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PuntoReciclaje> crear(Map<String, Object?> datos) async {
    final json =
        await _api.send('POST', '/puntos', body: datos) as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PuntoReciclaje> actualizar(int id, Map<String, Object?> datos) async {
    final json = await _api.send(
      'PUT',
      '/puntos/$id',
      body: datos,
    ) as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PuntoReciclaje> desactivar(int id) async {
    final json =
        await _api.send('DELETE', '/puntos/$id') as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PuntoReciclaje> reactivar(int id) async {
    final json = await _api.send(
      'POST',
      '/puntos/$id/reactivar',
    ) as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// Aplica [accion] a varios puntos; con [simular] no modifica nada.
  Future<ResultadoMasivo> accionMasiva(
    AccionMasiva accion,
    List<int> ids, {
    Map<String, Object?> extra = const <String, Object?>{},
    bool simular = false,
  }) async {
    final json = await _api.send(
      'POST',
      '/puntos/masivo',
      body: <String, Object?>{
        'accion': accion.api,
        'punto_ids': ids,
        ...extra,
        'simular': simular,
      },
    ) as Map<String, dynamic>;
    return ResultadoMasivo.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<PuntoReciclaje> simularLecturaIot(
    int id,
    Map<String, Object?> datos,
  ) async {
    final json = await _api.send(
      'POST',
      '/puntos/$id/simular-lectura',
      body: datos,
    ) as Map<String, dynamic>;
    return PuntoReciclaje.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> proponerPunto(Map<String, Object?> datos) =>
      _api.send('POST', '/chofer/solicitudes-punto', body: datos);

  Future<NotificacionesPuntos> listarSolicitudes() async {
    final json = await _api.send('GET', '/notificaciones/puntos');
    if (json is! Map<String, dynamic>) {
      return const NotificacionesPuntos.vacias();
    }
    final items = (json['data'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .where(
          (Map<String, dynamic> e) => e['id'] is int && e['latitud'] is num,
        )
        .map(SolicitudPunto.fromJson)
        .toList();
    final meta = json['meta'] as Map<String, dynamic>?;
    final pendientes =
        (meta?['pendientes_count'] as int?) ??
        items.where((SolicitudPunto s) => s.esPendiente).length;
    return NotificacionesPuntos(
      solicitudes: items,
      pendientesCount: pendientes,
    );
  }

  Future<void> aprobarSolicitud(int id) =>
      _api.send('POST', '/notificaciones/puntos/$id/aprobar');

  Future<void> rechazarSolicitud(int id, {required String motivoRechazo}) =>
      _api.send(
        'POST',
        '/notificaciones/puntos/$id/rechazar',
        body: <String, Object?>{'motivo_rechazo': motivoRechazo},
      );
}

final puntosRepositoryProvider = Provider<PuntosRepository>(
  (Ref ref) => PuntosRepository(ref.watch(apiClientProvider)),
);
