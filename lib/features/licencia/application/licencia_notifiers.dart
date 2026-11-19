import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../data/licencia_repository.dart';
import '../domain/licencia_chofer.dart';

final licenciaChoferProvider =
    AsyncNotifierProvider.autoDispose<LicenciaChoferNotifier, LicenciaChofer>(
      LicenciaChoferNotifier.new,
    );

class LicenciaChoferNotifier extends AsyncNotifier<LicenciaChofer> {
  @override
  Future<LicenciaChofer> build() =>
      ref.watch(licenciaRepositoryProvider).miLicencia();

  Future<void> subir({required String nombre, required Uint8List bytes}) async {
    final actualizada = await ref
        .read(licenciaRepositoryProvider)
        .subirPdf(nombre: nombre, bytes: bytes);
    state = AsyncData<LicenciaChofer>(actualizada);
  }

  Future<void> solicitarBorrado(String motivo) async {
    await ref.read(licenciaRepositoryProvider).solicitarBorrado(motivo);
    ref.invalidateSelf();
    await future;
  }

  Future<void> eliminar() async {
    final actualizada = await ref
        .read(licenciaRepositoryProvider)
        .eliminarMiPdf();
    state = AsyncData<LicenciaChofer>(actualizada);
  }
}

final notificacionesLicenciaProvider =
    AsyncNotifierProvider.autoDispose<
      NotificacionesLicenciaNotifier,
      NotificacionesLicencia
    >(NotificacionesLicenciaNotifier.new);

class NotificacionesLicenciaNotifier
    extends AsyncNotifier<NotificacionesLicencia> {
  @override
  Future<NotificacionesLicencia> build() async {
    try {
      return await ref.watch(licenciaRepositoryProvider).listarNotificaciones();
    } on ApiException catch (e) {
      // Compatibilidad con backends o pruebas donde el endpoint no exista.
      if (e.statusCode == 404) {
        return const NotificacionesLicencia.vacias();
      }
      rethrow;
    }
  }

  Future<void> aprobar(int solicitudId) async {
    await ref.read(licenciaRepositoryProvider).aprobarSolicitud(solicitudId);
    ref.invalidate(choferesProvider);
    ref.invalidateSelf();
    await future;
  }

  Future<void> rechazar(int solicitudId, {String? respuestaAdmin}) async {
    await ref
        .read(licenciaRepositoryProvider)
        .rechazarSolicitud(solicitudId, respuestaAdmin: respuestaAdmin);
    ref.invalidate(choferesProvider);
    ref.invalidateSelf();
    await future;
  }
}
