import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/camiones_repository.dart';
import '../domain/camion.dart';

final camionesProvider =
    AsyncNotifierProvider.autoDispose<CamionesNotifier, List<Camion>>(
      CamionesNotifier.new,
    );

class CamionesNotifier extends AsyncNotifier<List<Camion>> {
  @override
  Future<List<Camion>> build() =>
      ref.watch(camionesRepositoryProvider).listar();

  /// Crea (si [id] es null) o actualiza un camión; lanza `ApiException` si falla.
  Future<void> guardar(int? id, Map<String, Object?> datos) async {
    final repo = ref.read(camionesRepositoryProvider);
    if (id == null) {
      await repo.crear(datos);
    } else {
      await repo.actualizar(id, datos);
    }
    ref.invalidateSelf();
  }

  /// Aplica [datos] a los camiones [ids].
  Future<void> actualizarEnMasa(
    List<int> ids,
    Map<String, Object?> datos,
  ) async {
    await ref.read(camionesRepositoryProvider).actualizarEnMasa(ids, datos);
    ref.invalidateSelf();
  }

  /// Desactiva el camión; [motivo] queda registrado en la petición.
  Future<void> desactivar(int id, {required String motivo}) async {
    await ref.read(camionesRepositoryProvider).desactivar(id, motivo: motivo);
    ref.invalidateSelf();
  }

  /// Alterna la disponibilidad operativa del camión (`disponible` ↔ `mantenimiento`).
  Future<void> cambiarDisponibilidad(int id, {required bool disponible}) async {
    await ref.read(camionesRepositoryProvider).actualizar(id, <String, Object?>{
      'estado_operativo': disponible ? 'disponible' : 'mantenimiento',
    });
    ref.invalidateSelf();
    await future;
  }

  /// Reactiva un camión inactivo dejándolo nuevamente disponible.
  Future<void> reactivar(int id) async {
    await ref.read(camionesRepositoryProvider).actualizar(
      id,
      const <String, Object?>{'estado_operativo': 'disponible'},
    );
    ref.invalidateSelf();
  }
}
