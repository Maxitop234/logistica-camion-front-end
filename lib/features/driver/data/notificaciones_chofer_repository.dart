import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/notificacion_chofer.dart';

/// Repositorio REST para las notificaciones del chofer autenticado.
class NotificacionesChoferRepository {
  const NotificacionesChoferRepository(this._api);

  final ApiClient _api;

  Future<NotificacionesChoferEstado> listar() async {
    final json = await _api.send('GET', '/chofer/notificaciones');
    if (json is! Map<String, dynamic>) {
      return const NotificacionesChoferEstado.vacias();
    }
    final lista = (json['data'] as List<dynamic>? ?? const <dynamic>[])
        .where(
          (Object? e) =>
              e is Map<String, dynamic> &&
              e['id'] is int &&
              e['titulo'] is String,
        )
        .map(
          (Object? e) =>
              NotificacionChofer.fromJson(e as Map<String, dynamic>),
        )
        .toList();
    final meta = json['meta'] as Map<String, dynamic>?;
    final noLeidas =
        (meta?['no_leidas_count'] as int?) ??
        lista.where((NotificacionChofer n) => !n.leida).length;
    return NotificacionesChoferEstado(
      notificaciones: lista,
      noLeidasCount: noLeidas,
    );
  }

  Future<void> marcarLeida(int id) =>
      _api.send('POST', '/chofer/notificaciones/$id/leer');

  Future<void> marcarTodasLeidas() =>
      _api.send('POST', '/chofer/notificaciones/leer-todas');
}

final notificacionesChoferRepositoryProvider =
    Provider<NotificacionesChoferRepository>(
      (Ref ref) => NotificacionesChoferRepository(ref.watch(apiClientProvider)),
    );
