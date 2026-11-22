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

/// Gráfico de línea liviano para tendencias por período (sin librerías externas).
/// Muestra puntos, etiquetas legibles (≥ 14 px) y línea opcional de meta.
class GraficoLinea extends StatelessWidget {
  const GraficoLinea({
    super.key,
    required this.items,
    required this.formato,
    this.referencia,
    this.referenciaEtiqueta,
    this.alto = 165,
  });

  final List<ItemKpi> items;
  final String Function(double valor) formato;
  final double? referencia;
  final String? referenciaEtiqueta;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    if (items.length < 2) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.show_chart_rounded, color: scheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Se necesitan al menos 2 períodos para ver la tendencia',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final valores = <double>[
      for (final ItemKpi i in items) i.valor,
      ?referencia,
    ];
    final minVal = valores.reduce(math.min);
    final maxVal = valores.reduce(math.max);
    final baseMin = minVal < 0 ? minVal * 1.1 : 0.0;
    final techoMax = maxVal <= baseMin ? baseMin + 1 : maxVal * 1.15;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        const anchoPorItem = 92.0;
        final ancho = math.max(c.maxWidth, items.length * anchoPorItem);
        final contenido = SizedBox(
          width: ancho,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SizedBox(
                height: alto,
                child: CustomPaint(
                  painter: _LineaPainter(
                    items: items,
                    baseMin: baseMin,
                    techoMax: techoMax,
                    colorLinea: scheme.primary,
                    colorRelleno: scheme.primary.withValues(alpha: 0.14),
                    colorBordePunto: scheme.surface,
                    colorGrilla: scheme.outlineVariant,
                    colorReferencia: eco.pendiente,
                    referencia: referencia,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  for (final ItemKpi i in items)
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Text(
                            formato(i.valor),
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            i.etiqueta,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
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
                child: contenido,
              )
            else
              contenido,
            if (referencia != null && referenciaEtiqueta != null) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Container(width: 20, height: 3, color: eco.pendiente),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      referenciaEtiqueta!,
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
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

class _LineaPainter extends CustomPainter {
  const _LineaPainter({
    required this.items,
    required this.baseMin,
    required this.techoMax,
    required this.colorLinea,
    required this.colorRelleno,
    required this.colorBordePunto,
    required this.colorGrilla,
    required this.colorReferencia,
    this.referencia,
  });

  final List<ItemKpi> items;
  final double baseMin;
  final double techoMax;
  final Color colorLinea;
  final Color colorRelleno;
  final Color colorBordePunto;
  final Color colorGrilla;
  final Color colorReferencia;
  final double? referencia;

  double _yPara(double v, Size size) {
    const padTop = 14.0;
    const padBot = 12.0;
    final usable = math.max(1.0, size.height - padTop - padBot);
    final t = ((v - baseMin) / (techoMax - baseMin)).clamp(0.0, 1.0);
    return padTop + usable * (1.0 - t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final grillaPaint = Paint()
      ..color = colorGrilla.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = 14.0 + ((size.height - 26.0) * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grillaPaint);
    }

    if (referencia != null) {
      final yRef = _yPara(referencia!, size);
      final refPaint = Paint()
        ..color = colorReferencia
        ..strokeWidth = 2;
      for (double x = 0; x < size.width; x += 10) {
        canvas.drawLine(
          Offset(x, yRef),
          Offset(math.min(x + 6, size.width), yRef),
          refPaint,
        );
      }
    }

    final puntos = <Offset>[];
    final anchoCol = size.width / items.length;
    for (var i = 0; i < items.length; i++) {
      final x = anchoCol * i + anchoCol / 2;
      final y = _yPara(items[i].valor, size);
      puntos.add(Offset(x, y));
    }

    if (puntos.length >= 2) {
      final area = Path()..moveTo(puntos.first.dx, size.height - 12);
      for (final Offset p in puntos) {
        area.lineTo(p.dx, p.dy);
      }
      area
        ..lineTo(puntos.last.dx, size.height - 12)
        ..close();
      canvas.drawPath(area, Paint()..color = colorRelleno);

      final linea = Path()..moveTo(puntos.first.dx, puntos.first.dy);
      for (var i = 1; i < puntos.length; i++) {
        linea.lineTo(puntos[i].dx, puntos[i].dy);
      }
      canvas.drawPath(
        linea,
        Paint()
          ..color = colorLinea
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final puntoPaint = Paint()..color = colorLinea;
    final bordePaint = Paint()
      ..color = colorBordePunto
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (final Offset p in puntos) {
      canvas.drawCircle(p, 5, puntoPaint);
      canvas.drawCircle(p, 5, bordePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineaPainter old) =>
      old.items != items ||
      old.referencia != referencia ||
      old.colorLinea != colorLinea;
}
