import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../data/puntos_repository.dart';
import '../data/sectores_repository.dart';
import '../domain/punto_reciclaje.dart';
import '../domain/sector.dart';

/// Sectores de recolección activos (`GET /api/v1/sectores?activo=1`).
final sectoresProvider =
    AsyncNotifierProvider.autoDispose<SectoresNotifier, List<Sector>>(
      SectoresNotifier.new,
    );

class SectoresNotifier extends AsyncNotifier<List<Sector>> {
  @override
  Future<List<Sector>> build() =>
      ref.watch(sectoresRepositoryProvider).listarActivos();
}

/// Lista real de puntos de reciclaje del administrador (`GET /api/v1/puntos`).
final puntosAdminProvider =
    AsyncNotifierProvider.autoDispose<
      PuntosAdminNotifier,
      List<PuntoReciclaje>
    >(PuntosAdminNotifier.new);

class PuntosAdminNotifier extends AsyncNotifier<List<PuntoReciclaje>> {
  @override
  Future<List<PuntoReciclaje>> build() async {
    try {
      return await ref.watch(puntosRepositoryProvider).listarAdmin();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const <PuntoReciclaje>[];
      }
      rethrow;
    }
  }

  Future<PuntoReciclaje> crear(Map<String, Object?> datos) async {
    final creado = await ref.read(puntosRepositoryProvider).crear(datos);
    ref.invalidateSelf();
    await future;
    return creado;
  }

  Future<PuntoReciclaje> actualizar(int id, Map<String, Object?> datos) async {
    final actualizado = await ref
        .read(puntosRepositoryProvider)
        .actualizar(id, datos);
    ref.invalidateSelf();
    await future;
    return actualizado;
  }

  Future<void> desactivar(int id) async {
    await ref.read(puntosRepositoryProvider).desactivar(id);
    ref.invalidateSelf();
    await future;
  }

  Future<void> reactivar(int id) async {
    await ref.read(puntosRepositoryProvider).reactivar(id);
    ref.invalidateSelf();
    await future;
  }
}

/// Puntos activos en modo lectura para el chofer (`GET /api/v1/chofer/puntos`).
final puntosChoferProvider =
    AsyncNotifierProvider.autoDispose<
      PuntosChoferNotifier,
      List<PuntoReciclaje>
    >(PuntosChoferNotifier.new);

class PuntosChoferNotifier extends AsyncNotifier<List<PuntoReciclaje>> {
  @override
  Future<List<PuntoReciclaje>> build() async {
    try {
      return await ref.watch(puntosRepositoryProvider).listarChofer();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const <PuntoReciclaje>[];
      }
      rethrow;
    }
  }
}

/// Propuestas de nuevos puntos enviadas por choferes para la campana admin.
final notificacionesPuntosProvider =
    AsyncNotifierProvider.autoDispose<
      NotificacionesPuntosNotifier,
      NotificacionesPuntos
    >(NotificacionesPuntosNotifier.new);

class NotificacionesPuntosNotifier extends AsyncNotifier<NotificacionesPuntos> {
  @override
  Future<NotificacionesPuntos> build() async {
    try {
      return await ref.watch(puntosRepositoryProvider).listarSolicitudes();
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const NotificacionesPuntos.vacias();
      }
      rethrow;
    }
  }

  Future<void> aprobar(int solicitudId) async {
    await ref.read(puntosRepositoryProvider).aprobarSolicitud(solicitudId);
    ref.invalidate(puntosAdminProvider);
    ref.invalidateSelf();
    await future;
  }

  Future<void> rechazar(
    int solicitudId, {
    required String motivoRechazo,
  }) async {
    await ref
        .read(puntosRepositoryProvider)
        .rechazarSolicitud(solicitudId, motivoRechazo: motivoRechazo);
    ref.invalidateSelf();
    await future;
  }
}
