import 'package:flutter/material.dart';

/// Grilla responsiva de tarjetas con altura uniforme por fila y sin recortes:
/// - ≥ 1100 px: 3 columnas
/// - ≥ 680 px: 2 columnas
/// - < 680 px: 1 columna
class EcoCardGrid<T> extends StatelessWidget {
  const EcoCardGrid({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.spacing = 14,
  });

  final List<T> items;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final double spacing;

  static int columnasPara(double ancho) {
    if (ancho >= 1100) {
      return 3;
    }
    if (ancho >= 680) {
      return 2;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columnas = columnasPara(constraints.maxWidth);
        final filas = (items.length + columnas - 1) ~/ columnas;

        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: filas,
          separatorBuilder: (_, _) => SizedBox(height: spacing),
          itemBuilder: (BuildContext context, int filaIndex) {
            final inicio = filaIndex * columnas;
            if (columnas == 1) {
              return itemBuilder(context, items[inicio]);
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var col = 0; col < columnas; col++) ...<Widget>[
                    if (col > 0) SizedBox(width: spacing),
                    Expanded(
                      child: inicio + col < items.length
                          ? itemBuilder(context, items[inicio + col])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Interruptor tipo píldora con etiqueta visible «Disponible» (≥ 48×48 px)
/// para controlar la disponibilidad operativa de un camión o chofer.
class EcoDisponibilidadSwitch extends StatelessWidget {
  const EcoDisponibilidadSwitch({
    super.key,
    required this.value,
    required this.tooltip,
    required this.onChanged,
    this.etiqueta = 'Disponible',
    this.notaEstado,
  });

  final bool value;
  final String tooltip;
  final ValueChanged<bool>? onChanged;
  final String etiqueta;
  final String? notaEstado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final habilitado = onChanged != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: habilitado ? 0.65 : 0.4,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  etiqueta,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: habilitado
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
                ),
                if (notaEstado != null)
                  Text(
                    notaEstado!,
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Tooltip(
            message: tooltip,
            child: Semantics(
              label: tooltip,
              toggled: value,
              child: Switch(
                value: value,
                onChanged: onChanged,
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila estructurada de etiqueta + valor con ícono dentro de una tarjeta.
class EcoDatoFila extends StatelessWidget {
  const EcoDatoFila({
    super.key,
    required this.icon,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icon;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: scheme.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 2,
            children: <Widget>[
              Text(
                '$etiqueta:',
                style: TextStyle(
                  fontSize: 14,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
