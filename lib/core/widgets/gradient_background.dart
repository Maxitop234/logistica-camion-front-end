import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';

/// Fondo de toda la app: degradado verde del tema (claro u oscuro) con una
/// ilustración estática de paisaje de la Araucanía encima.
///
/// Se coloca una sola vez en `MaterialApp.builder`, detrás de todas las
/// pantallas, que usan Scaffold transparente. Todo el fondo está dentro de un
/// [RepaintBoundary]: se dibuja una vez y solo se repinta si cambia el tamaño
/// o el tema. Sin animaciones, sin imágenes y sin desenfoques.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[eco.fondoSuperior, eco.fondoInferior],
              ),
            ),
            child: CustomPaint(
              painter: AraucaniaPainter(
                lejano: eco.paisajeLejano,
                medio: eco.paisajeMedio,
                cercano: eco.paisajeCercano,
                camino: eco.paisajeCamino,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Ilustración en capas inspirada en la Araucanía: volcán al fondo, cerros,
/// araucarias y un camino curvo que representa las rutas.
///
/// Se dibuja sobre un lienzo de referencia de 1000 x 600 anclado abajo al
/// centro, escalado para cubrir el ancho y al menos el 60 % del alto. Así
/// escala bien en celulares angostos (se ve la parte central) y en web.
class AraucaniaPainter extends CustomPainter {
  const AraucaniaPainter({
    required this.lejano,
    required this.medio,
    required this.cercano,
    required this.camino,
  });

  /// Colores de las capas, de la más lejana a la más cercana, y del camino.
  final Color lejano;
  final Color medio;
  final Color cercano;
  final Color camino;

  static const double _ancho = 1000;
  static const double _alto = 600;

  @override
  void paint(Canvas canvas, Size size) {
    final escala = (size.width / _ancho) > (size.height * 0.6 / _alto)
        ? size.width / _ancho
        : size.height * 0.6 / _alto;
    canvas
      ..save()
      ..translate(
        (size.width - _ancho * escala) / 2,
        size.height - _alto * escala,
      )
      ..scale(escala);

    // Cordillera y volcán (capa más lejana).
    final cordillera = Paint()..color = lejano;
    canvas.drawPath(
      Path()
        ..moveTo(0, 600)
        ..lineTo(0, 360)
        ..quadraticBezierTo(110, 300, 230, 350)
        ..quadraticBezierTo(320, 305, 400, 380)
        ..quadraticBezierTo(600, 320, 800, 375)
        ..quadraticBezierTo(900, 335, 1000, 350)
        ..lineTo(1000, 600)
        ..close(),
      cordillera,
    );
    // Volcán de cumbre achatada.
    canvas.drawPath(
      Path()
        ..moveTo(330, 440)
        ..quadraticBezierTo(470, 330, 515, 232)
        ..lineTo(575, 232)
        ..quadraticBezierTo(640, 340, 800, 440)
        ..close(),
      cordillera,
    );

    // Cerros intermedios.
    canvas.drawPath(
      Path()
        ..moveTo(0, 600)
        ..lineTo(0, 440)
        ..quadraticBezierTo(210, 370, 430, 450)
        ..quadraticBezierTo(680, 520, 1000, 420)
        ..lineTo(1000, 600)
        ..close(),
      Paint()..color = medio,
    );

    // Cerros cercanos.
    final cerros = Paint()..color = cercano;
    canvas.drawPath(
      Path()
        ..moveTo(0, 600)
        ..lineTo(0, 510)
        ..quadraticBezierTo(250, 450, 520, 530)
        ..quadraticBezierTo(790, 590, 1000, 500)
        ..lineTo(1000, 600)
        ..close(),
      cerros,
    );

    // Camino curvo: una cinta que se angosta hacia el horizonte.
    canvas.drawPath(
      Path()
        ..moveTo(420, 600)
        ..cubicTo(540, 560, 360, 525, 520, 492)
        ..cubicTo(640, 468, 560, 452, 600, 440)
        ..lineTo(612, 442)
        ..cubicTo(585, 458, 660, 470, 548, 498)
        ..cubicTo(430, 528, 610, 565, 585, 600)
        ..close(),
      Paint()..color = camino,
    );

    // Araucarias: tronco largo y copa en "paraguas".
    _araucaria(canvas, cerros, 290, 520, 150);
    _araucaria(canvas, cerros, 705, 545, 120);
    _araucaria(canvas, cerros, 165, 515, 105);
    _araucaria(canvas, cerros, 865, 535, 135);
    _araucaria(canvas, cerros, 925, 525, 85);

    canvas.restore();
  }

  /// Dibuja una araucaria con la base en ([x], [base]) y altura [alto].
  void _araucaria(
    Canvas canvas,
    Paint pincel,
    double x,
    double base,
    double alto,
  ) {
    final tope = base - alto;
    canvas.drawRect(
      Rect.fromLTRB(x - alto * 0.018, tope, x + alto * 0.018, base),
      pincel,
    );
    // Dos pisos de copa achatada.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, tope),
        width: alto * 0.62,
        height: alto * 0.2,
      ),
      pincel,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, tope + alto * 0.17),
        width: alto * 0.42,
        height: alto * 0.14,
      ),
      pincel,
    );
  }

  @override
  bool shouldRepaint(AraucaniaPainter old) =>
      old.lejano != lejano ||
      old.medio != medio ||
      old.cercano != cercano ||
      old.camino != camino;
}
