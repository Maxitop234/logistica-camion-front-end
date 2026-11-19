import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../auth/application/auth_notifier.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../data/reactivacion_repository.dart';
import '../domain/estado_cuenta_chofer.dart';

final estadoCuentaChoferProvider =
    AsyncNotifierProvider.autoDispose<
      EstadoCuentaChoferNotifier,
      EstadoCuentaChofer
    >(EstadoCuentaChoferNotifier.new);

class EstadoCuentaChoferNotifier extends AsyncNotifier<EstadoCuentaChofer> {
  @override
  Future<EstadoCuentaChofer> build() async {
    final estado = await ref
        .watch(reactivacionRepositoryProvider)
        .estadoCuenta();
    if (estado.isActive) {
      await ref.read(authProvider.notifier).actualizarEstadoActivo(true);
    }
    return estado;
  }

  Future<void> actualizar() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> solicitar(String motivo) async {
    await ref
        .read(reactivacionRepositoryProvider)
        .solicitarReactivacion(motivo);
    ref.invalidateSelf();
    await future;
  }
}

final notificacionesReactivacionProvider =
    AsyncNotifierProvider.autoDispose<
      NotificacionesReactivacionNotifier,
      NotificacionesReactivacion
    >(NotificacionesReactivacionNotifier.new);

class NotificacionesReactivacionNotifier
    extends AsyncNotifier<NotificacionesReactivacion> {
  @override
  Future<NotificacionesReactivacion> build() async {
    try {
      return await ref
          .watch(reactivacionRepositoryProvider)
          .listarNotificaciones();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const NotificacionesReactivacion.vacias();
      }
      rethrow;
    }
  }

  Future<void> aprobar(int solicitudId) async {
    await ref.read(reactivacionRepositoryProvider).aprobar(solicitudId);
    ref.invalidate(choferesProvider);
    ref.invalidateSelf();
    await future;
  }

  Future<void> rechazar(
    int solicitudId, {
    required String motivoRechazo,
  }) async {
    await ref
        .read(reactivacionRepositoryProvider)
        .rechazar(solicitudId, motivoRechazo: motivoRechazo);
    ref.invalidate(choferesProvider);
    ref.invalidateSelf();
    await future;
  }
}
