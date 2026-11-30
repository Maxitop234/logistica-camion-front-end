import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../puntos/domain/punto_reciclaje.dart';

/// Tipo de punto que dibuja el mapa del administrador. Es solo de
/// visualización: se combina con los filtros de sector y de nivel.
enum FiltroTipoMapa {
  todos('Todos los tipos'),
  condominios('Solo condominios');

  const FiltroTipoMapa(this.etiqueta);

  final String etiqueta;

  bool incluye(PuntoReciclaje punto) =>
      this == todos || punto.tipoPunto == TipoPunto.condominio;
}

final filtroTipoMapaProvider =
    NotifierProvider<FiltroTipoMapaNotifier, FiltroTipoMapa>(
      FiltroTipoMapaNotifier.new,
    );

class FiltroTipoMapaNotifier extends Notifier<FiltroTipoMapa> {
  @override
  FiltroTipoMapa build() => FiltroTipoMapa.todos;

  void elegir(FiltroTipoMapa filtro) => state = filtro;
}
