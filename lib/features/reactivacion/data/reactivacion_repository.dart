import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/estado_cuenta_chofer.dart';

/// Repositorio REST para estado restringido de cuenta y solicitudes de reactivación.
class ReactivacionRepository {
  const ReactivacionRepository(this._api);

  final ApiClient _api;

  Future<EstadoCuentaChofer> estadoCuenta() async {
    final json =
        await _api.send('GET', '/chofer/estado-cuenta') as Map<String, dynamic>;
    return EstadoCuentaChofer.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<SolicitudReactivacionChofer> solicitarReactivacion(
    String motivo,
  ) async {
    final json =
        await _api.send(
              'POST',
              '/chofer/solicitud-reactivacion',
              body: <String, Object?>{'motivo': motivo},
            )
            as Map<String, dynamic>;
    return SolicitudReactivacionChofer.fromJson(
      json['data'] as Map<String, dynamic>,
    );
  }

  Future<NotificacionesReactivacion> listarNotificaciones() async {
    final json = await _api.send('GET', '/notificaciones/reactivaciones');
    if (json is! Map<String, dynamic>) {
      return const NotificacionesReactivacion.vacias();
    }
    final items = (json['data'] as List<dynamic>? ?? const <dynamic>[])
        .where(
          (Object? e) =>
              e is Map<String, dynamic> &&
              e['motivo'] is String &&
              e.containsKey('ciclo_desactivacion'),
        )
        .map(
          (Object? e) =>
              SolicitudReactivacionChofer.fromJson(e as Map<String, dynamic>),
        )
        .toList();
    final meta = json['meta'] as Map<String, dynamic>?;
    final pendientes =
        (meta?['pendientes_count'] as int?) ??
        items.where((SolicitudReactivacionChofer s) => s.esPendiente).length;
    return NotificacionesReactivacion(
      solicitudes: items,
      pendientesCount: pendientes,
    );
  }

  Future<void> aprobar(int solicitudId) =>
      _api.send('POST', '/notificaciones/reactivaciones/$solicitudId/aprobar');

  Future<void> rechazar(int solicitudId, {required String motivoRechazo}) =>
      _api.send(
        'POST',
        '/notificaciones/reactivaciones/$solicitudId/rechazar',
        body: <String, Object?>{'motivo_rechazo': motivoRechazo},
      );
}

final reactivacionRepositoryProvider = Provider<ReactivacionRepository>(
  (Ref ref) => ReactivacionRepository(ref.watch(apiClientProvider)),
);
