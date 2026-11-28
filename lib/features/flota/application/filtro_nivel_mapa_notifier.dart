import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../puntos/domain/punto_reciclaje.dart';
import '../../rutas/domain/estado_llenado.dart';

/// Filtro de selección múltiple por nivel del mapa del administrador.
///
/// Sin nada elegido equivale a «Todos»: todos los puntos activos. Los
/// desactivados solo aparecen si se elige «Desactivados».
class FiltroNivelMapa {
  const FiltroNivelMapa({
    this.niveles = const <EstadoLlenado>{},
    this.desactivados = false,
  });

  final Set<EstadoLlenado> niveles;
  final bool desactivados;

  bool get esTodos => niveles.isEmpty && !desactivados;

  bool incluye(PuntoReciclaje punto) {
    if (!punto.activo) {
      return desactivados;
    }
    if (esTodos) {
      return true;
    }
    // Un punto sin medición no pertenece a ningún nivel (nunca es «vacío»).
    return !punto.sinMedicion && niveles.contains(punto.estadoLlenado);
  }
}

final filtroNivelMapaProvider =
    NotifierProvider<FiltroNivelMapaNotifier, FiltroNivelMapa>(
      FiltroNivelMapaNotifier.new,
    );

class FiltroNivelMapaNotifier extends Notifier<FiltroNivelMapa> {
  @override
  FiltroNivelMapa build() => const FiltroNivelMapa();

  void alternarNivel(EstadoLlenado nivel) {
    final niveles = <EstadoLlenado>{...state.niveles};
    if (!niveles.remove(nivel)) {
      niveles.add(nivel);
    }
    state = FiltroNivelMapa(niveles: niveles, desactivados: state.desactivados);
  }

  void alternarDesactivados() => state = FiltroNivelMapa(
    niveles: state.niveles,
    desactivados: !state.desactivados,
  );

  void todos() => state = const FiltroNivelMapa();
}
