import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../data/notificaciones_chofer_repository.dart';
import '../domain/notificacion_chofer.dart';

final notificacionesChoferProvider =
    AsyncNotifierProvider.autoDispose<
      NotificacionesChoferNotifier,
      NotificacionesChoferEstado
    >(NotificacionesChoferNotifier.new);

class NotificacionesChoferNotifier
    extends AsyncNotifier<NotificacionesChoferEstado> {
  @override
  Future<NotificacionesChoferEstado> build() async {
    try {
      return await ref.watch(notificacionesChoferRepositoryProvider).listar();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const NotificacionesChoferEstado.vacias();
      }
      rethrow;
    }
  }

  Future<void> marcarLeida(int id) async {
    await ref.read(notificacionesChoferRepositoryProvider).marcarLeida(id);
    ref.invalidateSelf();
    await future;
  }

  Future<void> marcarTodasLeidas() async {
    await ref.read(notificacionesChoferRepositoryProvider).marcarTodasLeidas();
    ref.invalidateSelf();
    await future;
  }
}
