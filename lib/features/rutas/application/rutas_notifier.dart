import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/rutas_repository.dart';
import '../domain/ruta_activa.dart';

/// Filtros del listado de rutas (y fecha usada al generar).
class FiltroRutas {
  const FiltroRutas({required this.fecha, this.estado});

  final DateTime fecha;
  final EstadoRuta? estado;
}

final filtroRutasProvider = NotifierProvider<FiltroRutasNotifier, FiltroRutas>(
  FiltroRutasNotifier.new,
);

class FiltroRutasNotifier extends Notifier<FiltroRutas> {
  @override
  FiltroRutas build() {
    final hoy = DateTime.now();
    return FiltroRutas(fecha: DateTime(hoy.year, hoy.month, hoy.day));
  }

  void fecha(DateTime fecha) =>
      state = FiltroRutas(fecha: fecha, estado: state.estado);

  void estado(EstadoRuta? estado) =>
      state = FiltroRutas(fecha: state.fecha, estado: estado);
}

final rutasProvider =
    AsyncNotifierProvider.autoDispose<
      RutasNotifier,
      ConOrigen<List<RutaActiva>>
    >(RutasNotifier.new);

/// Listado de rutas del día elegido y generación de rutas nuevas.
class RutasNotifier extends AsyncNotifier<ConOrigen<List<RutaActiva>>> {
  @override
  Future<ConOrigen<List<RutaActiva>>> build() {
    final filtro = ref.watch(filtroRutasProvider);
    return ref
        .watch(rutasRepositoryProvider)
        .listar(fecha: filtro.fecha, estado: filtro.estado);
  }

  /// Cancela la ruta con su motivo y recarga el listado.
  Future<void> cancelar(int rutaId, String motivo) async {
    await ref.read(rutasRepositoryProvider).cancelar(rutaId, motivo);
    ref.invalidateSelf();
  }

  /// Genera la ruta y recarga el listado. Lanza `ApiException` si el backend
  /// la rechaza (p. ej. no hay puntos listos o el camión no está disponible).
  Future<ConOrigen<RutaActiva>> generar({
    required int camionId,
    required String camionPatente,
    required int choferId,
    required String choferNombre,
  }) async {
    final ruta = await ref
        .read(rutasRepositoryProvider)
        .generar(
          camionId: camionId,
          camionPatente: camionPatente,
          choferId: choferId,
          choferNombre: choferNombre,
          fecha: ref.read(filtroRutasProvider).fecha,
        );
    ref.invalidateSelf();
    return ruta;
  }
}
