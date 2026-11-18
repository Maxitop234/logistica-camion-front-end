import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/kpis/domain/kpi_dashboard.dart';
import '../theme/eco_colors.dart';
import 'eco_card.dart';

/// Gráficos livianos del tablero (sin librerías): barras horizontales para
/// rankings y barras verticales para series por periodo. Cada barra lleva su
/// valor en texto, así el dato no depende solo del color o del largo.

/// Barras horizontales: una fila por elemento con etiqueta, valor y barra.
/// Los valores negativos se dibujan con su valor absoluto y otro color.
class BarrasHorizontales extends StatelessWidget {
  const BarrasHorizontales({
    super.key,
    required this.items,
    required this.formato,
    this.destacarExtremos = false,
  });

  final List<ItemKpi> items;
  final String Function(ItemKpi item) formato;

  /// Marca el primero como "Mayor" y el último como "Menor" (lista ordenada).
  final bool destacarExtremos;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('Sin datos en el periodo.');
    }
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final maximo = items
        .map((ItemKpi i) => i.valor.abs())
        .reduce(math.max)
        .clamp(0.0001, double.infinity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < items.length; i++) ...<Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(items[i].etiqueta),
              Text(
                formato(items[i]),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              if (destacarExtremos && items.length > 1 && i == 0)
                const EcoStatusBadge(label: 'Mayor', ok: true),
              if (destacarExtremos && items.length > 1 && i == items.length - 1)
                const EcoStatusBadge(label: 'Menor', ok: false),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 12,
              color: scheme.surfaceContainerHighest,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: items[i].valor.abs() / maximo,
                heightFactor: 1,
                child: ColoredBox(
                  color: items[i].valor < 0
                      ? scheme.secondary
                      : destacarExtremos &&
                            items.length > 1 &&
                            i == items.length - 1
                      ? eco.pendiente
                      : scheme.primary,
                ),
              ),
            ),
          ),
          if (i < items.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// Barras verticales por periodo, con una línea de referencia opcional
/// (p. ej. línea base u objetivo). Con muchos periodos se desplaza en
/// horizontal.
class BarrasVerticales extends StatelessWidget {
  const BarrasVerticales({
    super.key,
    required this.items,
    required this.formato,
    this.referencia,
    this.referenciaEtiqueta,
    this.alto = 170,
  });

  final List<ItemKpi> items;
  final String Function(double valor) formato;
  final double? referencia;
  final String? referenciaEtiqueta;
  final double alto;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('Sin datos en el periodo.');
    }
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final maximo =
        math.max(
          items.map((ItemKpi i) => i.valor).reduce(math.max),
          referencia ?? 0,
        ) *
        1.15;
    const valorAlto = 24.0;
    final barrasAlto = alto - valorAlto;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        final ranura = math.max(76.0, c.maxWidth / items.length);
        final ancho = ranura * items.length;
        final grafico = SizedBox(
          width: ancho,
          child: Column(
            children: <Widget>[
              SizedBox(
                height: alto,
                child: Stack(
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        for (final ItemKpi i in items)
                          SizedBox(
                            width: ranura,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: <Widget>[
                                Text(
                                  formato(i.valor),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: ranura * 0.55,
                                  height: math.max(
                                    2,
                                    barrasAlto * i.valor / maximo,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (referencia != null)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: barrasAlto * referencia! / maximo,
                        child: Container(height: 2, color: eco.pendiente),
                      ),
                  ],
                ),
              ),
              Container(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (final ItemKpi i in items)
                    SizedBox(
                      width: ranura,
                      child: Text(
                        i.etiqueta,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (ancho > c.maxWidth)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: grafico,
              )
            else
              grafico,
            if (referencia != null && referenciaEtiqueta != null) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Container(width: 20, height: 3, color: eco.pendiente),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      referenciaEtiqueta!,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
