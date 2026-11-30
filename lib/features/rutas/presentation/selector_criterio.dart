import 'package:flutter/material.dart';

import '../domain/reparto_rutas.dart';

/// Selector «Elegir puntos por». Con [personalizada] muestra que los puntos se
/// eligieron a mano; al tocar un criterio se vuelve a la selección automática.
class SelectorCriterio extends StatelessWidget {
  const SelectorCriterio({
    super.key,
    required this.valor,
    required this.onCambio,
    this.personalizada = false,
    this.permiteCercanos = true,
    this.aviso,
  });

  final Criterio valor;
  final ValueChanged<Criterio> onCambio;
  final bool personalizada;
  final bool permiteCercanos;
  final String? aviso;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: <Widget>[
        const Text(
          'Elegir puntos por',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        // «null» es la selección personalizada.
        SegmentedButton<Criterio?>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: scheme.primary,
            selectedForegroundColor: scheme.onPrimary,
          ),
          segments: <ButtonSegment<Criterio?>>[
            for (final Criterio c in Criterio.values)
              ButtonSegment<Criterio?>(
                value: c,
                enabled: c == Criterio.llenos || permiteCercanos,
                label: Text(c.etiqueta, textAlign: TextAlign.center),
              ),
            if (personalizada)
              const ButtonSegment<Criterio?>(
                value: null,
                label: Text('Personalizada', textAlign: TextAlign.center),
              ),
          ],
          selected: <Criterio?>{personalizada ? null : valor},
          onSelectionChanged: (Set<Criterio?> s) {
            if (s.first case final Criterio c) {
              onCambio(c);
            }
          },
        ),
        if (aviso case final String texto)
          Text(
            texto,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
      ],
    );
  }
}
