import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../puntos/domain/punto_reciclaje.dart';

enum ModoEnRuta { todos, ocultar, soloChoferes }

/// Filtro «Puntos en ruta» del mapa; se combina con los de sector y nivel.
class FiltroEnRuta {
  const FiltroEnRuta({
    this.modo = ModoEnRuta.todos,
    this.choferIds = const <int>{},
  });

  final ModoEnRuta modo;

  /// Choferes elegidos para «Solo la ruta de».
  final Set<int> choferIds;

  bool incluye(PuntoReciclaje p) => switch (modo) {
    ModoEnRuta.todos => true,
    ModoEnRuta.ocultar => p.enRuta == null,
    ModoEnRuta.soloChoferes =>
      p.enRuta != null && choferIds.contains(p.enRuta!.choferId),
  };

  String get clave => '${modo.name}:${(choferIds.toList()..sort()).join(',')}';
}

final filtroEnRutaProvider =
    NotifierProvider<FiltroEnRutaNotifier, FiltroEnRuta>(
      FiltroEnRutaNotifier.new,
    );

class FiltroEnRutaNotifier extends Notifier<FiltroEnRuta> {
  @override
  FiltroEnRuta build() => const FiltroEnRuta();

  void todos() => state = const FiltroEnRuta();

  void ocultar() => state = const FiltroEnRuta(modo: ModoEnRuta.ocultar);

  /// Agrega o quita un chofer de «Solo la ruta de»; sin ninguno vuelve a todos.
  void alternarChofer(int choferId) {
    final ids = <int>{
      if (state.modo == ModoEnRuta.soloChoferes) ...state.choferIds,
    };
    if (!ids.remove(choferId)) {
      ids.add(choferId);
    }
    state = ids.isEmpty
        ? const FiltroEnRuta()
        : FiltroEnRuta(modo: ModoEnRuta.soloChoferes, choferIds: ids);
  }
}
