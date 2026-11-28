import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_map.dart';
import '../../rutas/domain/estado_llenado.dart';
import '../application/filtro_nivel_mapa_notifier.dart';

/// Leyenda del mapa que además filtra: niveles (varios a la vez),
/// «Desactivados» y «Todos». La marca ✓ indica lo elegido, no solo el color.
class FiltroNivelChips extends ConsumerWidget {
  const FiltroNivelChips({super.key, this.extras = const <Widget>[]});

  /// Elementos de leyenda que no filtran (camión, traza).
  final List<Widget> extras;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroNivelMapaProvider);
    final notifier = ref.read(filtroNivelMapaProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    Widget chip({
      required String texto,
      required bool elegido,
      required VoidCallback onTap,
      required Color fondo,
      required Color color,
    }) => FilterChip(
      label: Text(texto),
      selected: elegido,
      onSelected: (_) => onTap(),
      backgroundColor: fondo,
      selectedColor: fondo,
      checkmarkColor: color,
      side: BorderSide(color: elegido ? color : fondo, width: 2),
      labelStyle: TextStyle(
        color: color,
        fontWeight: FontWeight.w800,
        fontSize: 14,
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ...extras,
        chip(
          texto: 'Todos',
          elegido: filtro.esTodos,
          onTap: notifier.todos,
          fondo: scheme.surfaceContainerHighest,
          color: scheme.onSurface,
        ),
        for (final EstadoLlenado e in EstadoLlenado.values)
          chip(
            texto: e.etiqueta,
            elegido: filtro.niveles.contains(e),
            onTap: () => notifier.alternarNivel(e),
            fondo: coloresLlenado(context, e).fondo,
            color: coloresLlenado(context, e).texto,
          ),
        chip(
          texto: 'Desactivados',
          elegido: filtro.desactivados,
          onTap: notifier.alternarDesactivados,
          fondo: scheme.surfaceContainerHighest,
          color: scheme.onSurfaceVariant,
        ),
      ],
    );
  }
}
