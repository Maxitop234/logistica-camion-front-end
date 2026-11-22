import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/mapa_config.dart';
import '../providers.dart';

/// Matriz de filtro oscuro suave (inversión + rotación de tono 180° atenuada):
/// oscurece las teselas claras de OSM conservando azules para agua y verdes
/// para parques sin brillos fuertes sobre el tema oscuro.
const List<double> _matrizModoOscuro = <double>[
  0.505,
  -1.258,
  -0.127,
  0,
  236,
  -0.375,
  -0.378,
  -0.127,
  0,
  236,
  -0.375,
  -1.258,
  0.753,
  0,
  236,
  0,
  0,
  0,
  1,
  0,
];

/// Tratamiento de teselas oscuras compartido por todos los mapas en tema oscuro.
Widget tileBuilderModoOscuro(
  BuildContext context,
  Widget tileWidget,
  TileImage tile,
) {
  return ColorFiltered(
    colorFilter: const ColorFilter.matrix(_matrizModoOscuro),
    child: tileWidget,
  );
}

/// Capa de teselas común a todos los mapas: toma la URL, el user-agent y la
/// variante oscura de [MapaConfig], así que cambiar de proveedor no toca ninguna
/// pantalla. Sin URL oscura propia, oscurece las teselas con un filtro.
class CapaTeselas extends ConsumerWidget {
  const CapaTeselas({super.key, this.tileDisplay});

  /// Transición de aparición de cada tesela (por defecto la de `flutter_map`).
  final TileDisplay? tileDisplay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final urlOscura = esOscuro && MapaConfig.tilesUrlOscuro.isNotEmpty;
    final tileProvider = ref.watch(mapTileProviderProvider);
    return TileLayer(
      urlTemplate: urlOscura ? MapaConfig.tilesUrlOscuro : MapaConfig.tilesUrl,
      userAgentPackageName: MapaConfig.userAgentPackage,
      tileProvider: tileProvider,
      tileBuilder: esOscuro && !urlOscura ? tileBuilderModoOscuro : null,
      tileDisplay:
          tileDisplay ??
          (tileProvider != null
              ? const TileDisplay.instantaneous()
              : const TileDisplay.fadeIn()),
    );
  }
}
