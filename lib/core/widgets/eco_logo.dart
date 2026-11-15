import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';

/// Logo de EcoRuta: símbolo de reciclaje de tres flechas (Terranova).
///
/// Se dibuja con un [CustomPainter] (vectorial, sin imágenes ni paquetes) con
/// los tres verdes de [EcoColors]. La misma geometría está en
/// `assets/images/logo_reciclaje.svg` y en `tool/generar_iconos.py`.
class EcoLogo extends StatelessWidget {
  const EcoLogo({super.key, this.size = 40});

  /// Lado del cuadrado donde se dibuja el símbolo.
  final double size;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Semantics(
      label: 'Logo de Terranova: símbolo de reciclaje',
      image: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(size),
            painter: RecycleSymbolPainter(
              colores: <Color>[eco.logoA, eco.logoB, eco.logoC],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinta las tres flechas formando un triángulo, una por lado.
class RecycleSymbolPainter extends CustomPainter {
  const RecycleSymbolPainter({required this.colores});

  /// Un color por flecha (3 en total).
  final List<Color> colores;

  /// Polígonos de las flechas en coordenadas unitarias (triángulo de radio 1
  /// centrado en el origen); se calculan una sola vez.
  static final List<List<Offset>> _flechas = List<List<Offset>>.generate(
    3,
    _puntosFlecha,
  );

  static Offset _vertice(int k) {
    final angulo = (-90 + 120 * k) * math.pi / 180;
    return Offset.fromDirection(angulo);
  }

  /// Puntos de la flecha [k]: cuerpo rectangular más punta triangular, sobre
  /// el lado k del triángulo.
  static List<Offset> _puntosFlecha(int k) {
    final a = _vertice(k);
    final b = _vertice((k + 1) % 3);
    final largo = (b - a).distance;
    final u = (b - a) / largo;
    final n = Offset(-u.dy, u.dx);
    Offset en(double t, double w) => a + u * (t * largo) + n * w;
    return <Offset>[
      en(0.10, -0.09),
      en(0.64, -0.09),
      en(0.64, -0.21),
      en(0.94, 0),
      en(0.64, 0.21),
      en(0.64, 0.09),
      en(0.10, 0.09),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final radio = size.shortestSide * 0.44;
    final centro = Offset(size.width / 2, size.height / 2 + radio * 0.06);
    for (var k = 0; k < 3; k++) {
      final puntos = _flechas[k]
          .map((Offset p) => centro + p * radio)
          .toList(growable: false);
      final camino = Path()..addPolygon(puntos, true);
      final pincel = Paint()..color = colores[k];
      canvas.drawPath(camino, pincel);
      // Contorno fino redondeado para suavizar las esquinas.
      canvas.drawPath(
        camino,
        pincel
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.04 * radio
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(RecycleSymbolPainter old) =>
      old.colores[0] != colores[0] ||
      old.colores[1] != colores[1] ||
      old.colores[2] != colores[2];
}
