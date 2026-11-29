import 'package:flutter/material.dart';

import '../../../core/widgets/eco_map.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../rutas/domain/estado_llenado.dart';

/// «Mostrando X de Y puntos» y el desglose por nivel de lo que se ve.
class ContadorPuntos extends StatelessWidget {
  const ContadorPuntos({
    super.key,
    required this.visibles,
    required this.total,
  });

  /// Los mismos puntos que dibujan el mapa y la lista de contenedores.
  final List<PuntoReciclaje> visibles;

  /// Puntos del sector o día elegido, antes de los demás filtros.
  final int total;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final porNivel = <EstadoLlenado, int>{};
    var sinMedicion = 0;
    var desactivados = 0;
    for (final PuntoReciclaje p in visibles) {
      if (!p.activo) {
        desactivados++;
      } else if (p.sinMedicion) {
        sinMedicion++;
      } else {
        porNivel[p.estadoLlenado] = (porNivel[p.estadoLlenado] ?? 0) + 1;
      }
    }

    Widget etiqueta(String texto, Color fondo, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          'Mostrando ${visibles.length} de $total '
          '${total == 1 ? 'punto' : 'puntos'}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        for (final EstadoLlenado e in EstadoLlenado.values.reversed)
          if (porNivel[e] case final int n?)
            etiqueta(
              '${e.etiqueta} $n',
              coloresLlenado(context, e).fondo,
              coloresLlenado(context, e).texto,
            ),
        if (sinMedicion > 0)
          etiqueta(
            'Sin medición $sinMedicion',
            scheme.surfaceContainerHighest,
            scheme.onSurface,
          ),
        if (desactivados > 0)
          etiqueta(
            'Desactivados $desactivados',
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          ),
      ],
    );
  }
}
