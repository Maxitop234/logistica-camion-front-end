import 'package:flutter/material.dart';

import 'zoom_levels.dart';

/// Botones − / porcentaje / + de una escala de zoom. Pulsar el porcentaje
/// vuelve al tamaño normal. El + se desactiva con [canIncrease] = false (el
/// siguiente nivel ya no cabe) y el − en el nivel mínimo.
class ZoomControls extends StatelessWidget {
  const ZoomControls({
    super.key,
    required this.zoom,
    required this.canIncrease,
    required this.onIncrease,
    required this.onDecrease,
    required this.onReset,
    required this.target,
  });

  /// Nivel mostrado (%).
  final int zoom;
  final bool canIncrease;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;
  final VoidCallback onReset;

  /// Qué agranda, para los textos de ayuda: "menú" o "vista".
  final String target;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          icon: const Icon(Icons.remove_rounded),
          tooltip: 'Reducir $target',
          visualDensity: VisualDensity.compact,
          onPressed: zoom > zoomMin ? onDecrease : null,
        ),
        Tooltip(
          message: 'Restablecer $target',
          child: TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(52, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: scheme.onSurface,
            ),
            onPressed: onReset,
            child: Text('$zoom%'),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Agrandar $target',
          visualDensity: VisualDensity.compact,
          onPressed: canIncrease ? onIncrease : null,
        ),
      ],
    );
  }
}
