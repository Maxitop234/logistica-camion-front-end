import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';
import 'eco_logo.dart';

/// Ilustración vectorial fija de un camión recolector Terranova (verde/blanco
/// con símbolo de reciclaje en la carrocería). Idéntica para todos los
/// camiones de la flota y nítida a cualquier nivel de zoom.
class EcoCamionIcon extends StatelessWidget {
  const EcoCamionIcon({super.key, this.size = 56});

  /// Lado del contenedor cuadrado (la ilustración se adapta proporcionalmente).
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final esOscuro = scheme.brightness == Brightness.dark;

    return Semantics(
      label: 'Camión recolector Terranova',
      image: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(
                alpha: esOscuro ? 0.55 : 0.72,
              ),
              borderRadius: BorderRadius.circular(size * 0.28),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            padding: EdgeInsets.all(size * 0.08),
            child: CustomPaint(
              painter: EcoCamionPainter(
                verdeClaro: eco.logoClaro,
                verdeOscuro: eco.logoOscuro,
                verdeMarca: const Color(0xFF266B45),
                esOscuro: esOscuro,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dibuja un camión recolector de perfil sobre un lienzo normalizado 100×80.
class EcoCamionPainter extends CustomPainter {
  const EcoCamionPainter({
    required this.verdeClaro,
    required this.verdeOscuro,
    required this.verdeMarca,
    required this.esOscuro,
  });

  final Color verdeClaro;
  final Color verdeOscuro;
  final Color verdeMarca;
  final bool esOscuro;

  static const double _ancho = 100;
  static const double _alto = 80;

  @override
  void paint(Canvas canvas, Size size) {
    final escalaX = size.width / _ancho;
    final escalaY = size.height / _alto;
    final escala = escalaX < escalaY ? escalaX : escalaY;
    final offsetX = (size.width - _ancho * escala) / 2;
    final offsetY = (size.height - _alto * escala) / 2;

    canvas
      ..save()
      ..translate(offsetX, offsetY)
      ..scale(escala);

    const Color carroceriaBlanca = Color(0xFFF7FBF8);
    const Color bordeCabina = Color(0xFF1A4730);
    const Color chasis = Color(0xFF26382E);
    const Color neumatico = Color(0xFF1F2B24);
    const Color llanta = Color(0xFFDCE8DF);
    const Color parabrisas = Color(0xFFB5DFEB);
    const Color foco = Color(0xFFFFD166);

    // Sombra suave bajo el camión.
    canvas.drawOval(
      const Rect.fromLTRB(8, 67, 94, 74),
      Paint()..color = const Color(0xFF12331F).withValues(alpha: 0.16),
    );

    // Chasis inferior.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(10, 54, 92, 62),
        const Radius.circular(3),
      ),
      Paint()..color = chasis,
    );

    // Caja recolectora verde principal.
    final cajaRect = RRect.fromRectAndCorners(
      const Rect.fromLTRB(8, 17, 64, 56),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(5),
      bottomLeft: const Radius.circular(4),
      bottomRight: const Radius.circular(2),
    );
    canvas.drawRRect(cajaRect, Paint()..color = verdeMarca);

    // Panel blanco central en la carrocería para destacar el logo de reciclaje.
    final panelBlanco = RRect.fromRectAndRadius(
      const Rect.fromLTRB(14, 22, 58, 50),
      const Radius.circular(6),
    );
    canvas.drawRRect(panelBlanco, Paint()..color = carroceriaBlanca);

    // Franja superior lima Terranova sobre la caja.
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTRB(8, 17, 64, 23),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(5),
      ),
      Paint()..color = verdeClaro,
    );

    // Tolva trasera compactadora (izquierda).
    final tolva = Path()
      ..moveTo(8, 22)
      ..lineTo(3, 30)
      ..lineTo(3, 52)
      ..lineTo(8, 56)
      ..close();
    canvas.drawPath(tolva, Paint()..color = verdeOscuro);

    // Símbolo de reciclaje en la carrocería reutilizando RecycleSymbolPainter.
    canvas
      ..save()
      ..translate(24, 24);
    RecycleSymbolPainter(
      claro: verdeClaro,
      oscuro: verdeOscuro,
    ).paint(canvas, const Size.square(24));
    canvas.restore();

    // Cabina blanca delantera (derecha).
    final cabina = Path()
      ..moveTo(65, 25)
      ..lineTo(80, 25)
      ..quadraticBezierTo(86, 25, 89, 31)
      ..lineTo(94, 42)
      ..lineTo(94, 56)
      ..lineTo(65, 56)
      ..close();
    canvas.drawPath(cabina, Paint()..color = carroceriaBlanca);
    canvas.drawPath(
      cabina,
      Paint()
        ..color = bordeCabina
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );

    // Franja verde en la puerta de la cabina.
    canvas.drawRect(
      const Rect.fromLTRB(66, 46, 93, 51),
      Paint()..color = verdeMarca,
    );

    // Parabrisas.
    final vidrio = Path()
      ..moveTo(70, 29)
      ..lineTo(81, 29)
      ..quadraticBezierTo(84, 29, 86, 33)
      ..lineTo(89, 41)
      ..lineTo(70, 41)
      ..close();
    canvas.drawPath(vidrio, Paint()..color = parabrisas);
    canvas.drawPath(
      vidrio,
      Paint()
        ..color = bordeCabina.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Foco delantero.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(90, 49, 95, 54),
        const Radius.circular(2),
      ),
      Paint()..color = foco,
    );

    // Ruedas trasera y delantera.
    _rueda(canvas, const Offset(25, 61), neumatico, llanta);
    _rueda(canvas, const Offset(78, 61), neumatico, llanta);

    canvas.restore();
  }

  static void _rueda(
    Canvas canvas,
    Offset centro,
    Color neumatico,
    Color llanta,
  ) {
    canvas.drawCircle(centro, 9.2, Paint()..color = neumatico);
    canvas.drawCircle(centro, 4.6, Paint()..color = llanta);
    canvas.drawCircle(centro, 1.8, Paint()..color = neumatico);
  }

  @override
  bool shouldRepaint(EcoCamionPainter old) =>
      old.verdeClaro != verdeClaro ||
      old.verdeOscuro != verdeOscuro ||
      old.verdeMarca != verdeMarca ||
      old.esOscuro != esOscuro;
}
