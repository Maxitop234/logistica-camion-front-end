import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';

/// Logo de EcoRuta: símbolo de reciclaje de tres flechas en dos tonos de verde.
///
/// Se dibuja con un [CustomPainter] (vectorial, sin imágenes ni paquetes) con
/// los colores de [EcoColors]. La misma geometría está en
/// `assets/images/logo_reciclaje.svg` y en `tool/generar_iconos.py`, que
/// imprime las listas de puntos de abajo.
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
              claro: eco.logoClaro,
              oscuro: eco.logoOscuro,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinta las tres flechas del símbolo: cada una tiene una cola oscura y un
/// cuerpo claro con la punta.
class RecycleSymbolPainter extends CustomPainter {
  const RecycleSymbolPainter({required this.claro, required this.oscuro});

  /// Verde del cuerpo y la punta de cada flecha.
  final Color claro;

  /// Verde de la cola de cada flecha.
  final Color oscuro;

  /// Colas de las 3 flechas, en coordenadas unitarias centradas en el origen.
  static const List<List<Offset>> _colas = <List<Offset>>[
    <Offset>[
      Offset(-0.4537, -0.4476),
      Offset(-0.2137, -0.7809),
      Offset(-0.0093, -0.7809),
      Offset(0.0796, -0.5809),
      Offset(-0.1470, -0.2565),
    ],
    <Offset>[
      Offset(0.6322, -0.2834),
      Offset(0.8009, 0.0911),
      Offset(0.6986, 0.2682),
      Offset(0.4810, 0.2451),
      Offset(0.3133, -0.1134),
    ],
    <Offset>[
      Offset(-0.0529, 0.5749),
      Offset(-0.4616, 0.5337),
      Offset(-0.5638, 0.3567),
      Offset(-0.4351, 0.1797),
      Offset(-0.0408, 0.2138),
    ],
  ];

  /// Cuerpos (con la punta) de las 3 flechas, en las mismas coordenadas.
  static const List<List<Offset>> _cuerpos = <List<Offset>>[
    <Offset>[
      Offset(-0.0093, -0.7809),
      Offset(0.3463, -0.7809),
      Offset(0.4307, -0.7231),
      Offset(0.5085, -0.6187),
      Offset(0.6418, -0.6787),
      Offset(0.4796, -0.3076),
      Offset(0.0485, -0.3298),
      Offset(0.1752, -0.4298),
      Offset(0.0796, -0.5809),
    ],
    <Offset>[
      Offset(0.6986, 0.2682),
      Offset(0.5209, 0.5761),
      Offset(0.4286, 0.6203),
      Offset(0.2993, 0.6354),
      Offset(0.2846, 0.7809),
      Offset(0.0443, 0.4549),
      Offset(0.2791, 0.0926),
      Offset(0.3023, 0.2523),
      Offset(0.4810, 0.2451),
    ],
    <Offset>[
      Offset(-0.5638, 0.3567),
      Offset(-0.7416, 0.0488),
      Offset(-0.7338, -0.0533),
      Offset(-0.6822, -0.1728),
      Offset(-0.8009, -0.2583),
      Offset(-0.3984, -0.3034),
      Offset(-0.2020, 0.0811),
      Offset(-0.3520, 0.0214),
      Offset(-0.4351, 0.1797),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final radio = size.shortestSide * 0.5 / 0.81;
    final centro = Offset(size.width / 2, size.height / 2);
    final contorno = 0.05 * radio;
    for (var k = 0; k < 3; k++) {
      _poligono(canvas, _colas[k], centro, radio, oscuro, contorno);
      _poligono(canvas, _cuerpos[k], centro, radio, claro, contorno);
    }
  }

  /// Dibuja un polígono relleno con un contorno fino del mismo color para
  /// redondear las esquinas.
  static void _poligono(
    Canvas canvas,
    List<Offset> puntos,
    Offset centro,
    double radio,
    Color color,
    double contorno,
  ) {
    final camino = Path()
      ..addPolygon(
        puntos.map((Offset p) => centro + p * radio).toList(growable: false),
        true,
      );
    canvas.drawPath(camino, Paint()..color = color);
    canvas.drawPath(
      camino,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = contorno
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(RecycleSymbolPainter old) =>
      old.claro != claro || old.oscuro != oscuro;
}
