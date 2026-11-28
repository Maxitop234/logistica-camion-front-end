import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selección de puntos del mapa del administrador, compartida por el mapa y la
/// lista de contenedores.
class SeleccionPuntos {
  const SeleccionPuntos({this.activa = false, this.ids = const <int>{}});

  /// Modo «Seleccionar»: tocar un punto lo marca en vez de abrir su detalle.
  final bool activa;
  final Set<int> ids;
}

final seleccionPuntosProvider =
    NotifierProvider.autoDispose<SeleccionPuntosNotifier, SeleccionPuntos>(
      SeleccionPuntosNotifier.new,
    );

class SeleccionPuntosNotifier extends Notifier<SeleccionPuntos> {
  @override
  SeleccionPuntos build() => const SeleccionPuntos();

  void activar() => state = SeleccionPuntos(activa: true, ids: state.ids);

  /// Sale del modo «Seleccionar» y olvida lo marcado.
  void salir() => state = const SeleccionPuntos();

  void alternar(int id) {
    final ids = <int>{...state.ids};
    if (!ids.remove(id)) {
      ids.add(id);
    }
    state = SeleccionPuntos(activa: true, ids: ids);
  }

  void agregar(Iterable<int> nuevos) => state = SeleccionPuntos(
    activa: true,
    ids: <int>{...state.ids, ...nuevos},
  );

  void limpiar() => state = SeleccionPuntos(activa: state.activa);
}
