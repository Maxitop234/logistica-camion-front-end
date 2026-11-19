import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../reactivacion/application/reactivacion_notifiers.dart';
import '../data/choferes_repository.dart';
import '../domain/chofer.dart';

final choferesProvider =
    AsyncNotifierProvider.autoDispose<ChoferesNotifier, List<Chofer>>(
      ChoferesNotifier.new,
    );

class ChoferesNotifier extends AsyncNotifier<List<Chofer>> {
  @override
  Future<List<Chofer>> build() =>
      ref.watch(choferesRepositoryProvider).listar();

  /// Crea (si [id] es null) o actualiza un chofer; lanza `ApiException` si falla.
  Future<void> guardar(int? id, Map<String, Object?> datos) async {
    final repo = ref.read(choferesRepositoryProvider);
    if (id == null) {
      await repo.crear(datos);
    } else {
      await repo.actualizar(id, datos);
    }
    ref.invalidateSelf();
  }

  /// Desactiva al chofer guardando el motivo; el backend también libera su camión.
  Future<void> desactivar(int id, {required String motivo}) async {
    await ref.read(choferesRepositoryProvider).desactivar(id, motivo: motivo);
    ref.invalidateSelf();
  }

  /// Reactiva manualmente al chofer y refresca notificaciones pendientes.
  Future<void> reactivar(int id) async {
    await ref.read(choferesRepositoryProvider).reactivar(id);
    ref.invalidate(notificacionesReactivacionProvider);
    ref.invalidateSelf();
  }
}
