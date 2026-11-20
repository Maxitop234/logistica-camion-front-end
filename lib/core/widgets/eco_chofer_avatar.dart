import 'package:flutter/material.dart';

import '../../features/choferes/domain/avatar_config.dart';
import '../theme/eco_colors.dart';

/// Avatar circular vectorial ilustrado del chofer (con chaleco verde Terranova)
/// que refleja dinámicamente su [AvatarConfig].
class EcoChoferAvatar extends StatelessWidget {
  const EcoChoferAvatar({
    super.key,
    this.config = AvatarConfig.predeterminado,
    this.size = 52,
    this.semanticLabel = 'Avatar del chofer',
  });

  final AvatarConfig config;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final esOscuro = scheme.brightness == Brightness.dark;

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.primary.withValues(alpha: esOscuro ? 0.55 : 0.35),
                width: size >= 80 ? 2.5 : 1.6,
              ),
            ),
            child: ClipOval(
              child: CustomPaint(
                size: Size.square(size),
                painter: EcoChoferAvatarPainter(
                  config: config,
                  fondo: esOscuro
                      ? const Color(0xFF1F4834)
                      : const Color(0xFFD6EEDD),
                  chalecoBase: const Color(0xFF266B45),
                  chalecoLima: eco.logoClaro,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dibuja el busto del chofer sobre un lienzo normalizado 100×100.
class EcoChoferAvatarPainter extends CustomPainter {
  const EcoChoferAvatarPainter({
    required this.config,
    required this.fondo,
    required this.chalecoBase,
    required this.chalecoLima,
  });

  final AvatarConfig config;
  final Color fondo;
  final Color chalecoBase;
  final Color chalecoLima;

  static const double _lado = 100;

  Color get _piel => switch (config.tonoPiel) {
    'claro' => const Color(0xFFF5D5BE),
    'medio_claro' => const Color(0xFFE6B997),
    'medio' => const Color(0xFFCC936B),
    'moreno' => const Color(0xFFA46B47),
    'oscuro' => const Color(0xFF6E452C),
    _ => const Color(0xFFE6B997),
  };

  Color get _pelo => switch (config.colorPelo) {
    'negro' => const Color(0xFF1F1D20),
    'castano' => const Color(0xFF5A3825),
    'rubio' => const Color(0xFFC99E4E),
    'pelirrojo' => const Color(0xFFA64228),
    'canoso' => const Color(0xFFB7BDC2),
    _ => const Color(0xFF5A3825),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final escala = size.shortestSide / _lado;
    final dx = (size.width - _lado * escala) / 2;
    final dy = (size.height - _lado * escala) / 2;

    canvas
      ..save()
      ..translate(dx, dy)
      ..scale(escala);

    final piel = _piel;
    final pielSombra = Color.lerp(piel, const Color(0xFF3E1E0F), 0.16)!;
    final pelo = _pelo;
    final peloSombra = Color.lerp(pelo, const Color(0xFF000000), 0.22)!;

    // Fondo circular.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _lado, _lado),
      Paint()..color = fondo,
    );

    // 1. Capa trasera de pelo (para estilos largos, ondas, moño, rizado).
    _pintarPeloTrasero(canvas, pelo, peloSombra);

    // 2. Torso: polera clara + chaleco verde Terranova con cintas reflectantes.
    final torso = Path()
      ..moveTo(14, 102)
      ..quadraticBezierTo(18, 76, 36, 73)
      ..lineTo(64, 73)
      ..quadraticBezierTo(82, 76, 86, 102)
      ..close();
    canvas.drawPath(torso, Paint()..color = chalecoBase);

    // Polera interior en escote V.
    final escote = Path()
      ..moveTo(41, 73)
      ..lineTo(50, 88)
      ..lineTo(59, 73)
      ..close();
    canvas.drawPath(escote, Paint()..color = const Color(0xFFF3F8F4));

    // Cintas reflectantes lima del chaleco de seguridad.
    final cintaPaint = Paint()..color = chalecoLima;
    canvas.drawRect(const Rect.fromLTRB(28, 75, 34, 102), cintaPaint);
    canvas.drawRect(const Rect.fromLTRB(66, 75, 72, 102), cintaPaint);
    canvas.drawRect(const Rect.fromLTRB(20, 90, 80, 95), cintaPaint);

    // 3. Cuello.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(43, 60, 57, 78),
        const Radius.circular(6),
      ),
      Paint()..color = pielSombra,
    );

    // 4. Orejas.
    canvas.drawCircle(const Offset(30.5, 48), 4.6, Paint()..color = piel);
    canvas.drawCircle(const Offset(69.5, 48), 4.6, Paint()..color = piel);

    // 5. Rostro ovalado.
    canvas.drawOval(
      const Rect.fromLTRB(31, 25, 69, 68),
      Paint()..color = piel,
    );

    // 6. Rasgos faciales: cejas, ojos, nariz y sonrisa.
    final cejaPaint = Paint()
      ..color = peloSombra
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(37, 42)
        ..quadraticBezierTo(41.5, 40, 45.5, 41.5),
      cejaPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(54.5, 41.5)
        ..quadraticBezierTo(58.5, 40, 63, 42),
      cejaPaint,
    );

    final ojoPaint = Paint()..color = const Color(0xFF1F2421);
    canvas.drawCircle(const Offset(41.5, 47.5), 2.5, ojoPaint);
    canvas.drawCircle(const Offset(58.5, 47.5), 2.5, ojoPaint);
    final brilloOjo = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(const Offset(42.2, 46.8), 0.8, brilloOjo);
    canvas.drawCircle(const Offset(59.2, 46.8), 0.8, brilloOjo);

    // Mejillas cálidas muy sutiles.
    final mejilla = Paint()
      ..color = const Color(0xFFD96B52).withValues(alpha: 0.16);
    canvas.drawOval(const Rect.fromLTRB(34, 51, 41, 55.5), mejilla);
    canvas.drawOval(const Rect.fromLTRB(59, 51, 66, 55.5), mejilla);

    // Nariz discreta.
    canvas.drawPath(
      Path()
        ..moveTo(50, 49)
        ..quadraticBezierTo(51.5, 52.5, 49.5, 54),
      Paint()
        ..color = pielSombra
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // Sonrisa amable.
    canvas.drawPath(
      Path()
        ..moveTo(43.5, 57.5)
        ..quadraticBezierTo(50, 62.5, 56.5, 57.5),
      Paint()
        ..color = const Color(0xFF5C2E24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round,
    );

    // 7. Capa frontal de pelo según peinado.
    _pintarPeloFrontal(canvas, pelo, peloSombra);

    // 8. Lentes opcionales.
    if (config.lentes) {
      _pintarLentes(canvas);
    }

    canvas.restore();
  }

  void _pintarPeloTrasero(Canvas canvas, Color pelo, Color peloSombra) {
    final paint = Paint()..color = pelo;
    final sombraPaint = Paint()..color = peloSombra;

    switch (config.peinado) {
      case 'largo':
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            const Rect.fromLTRB(23, 25, 77, 82),
            topLeft: const Radius.circular(26),
            topRight: const Radius.circular(26),
            bottomLeft: const Radius.circular(14),
            bottomRight: const Radius.circular(14),
          ),
          paint,
        );
      case 'ondas':
        final path = Path()
          ..moveTo(26, 36)
          ..quadraticBezierTo(18, 48, 24, 58)
          ..quadraticBezierTo(18, 70, 27, 81)
          ..lineTo(73, 81)
          ..quadraticBezierTo(82, 70, 76, 58)
          ..quadraticBezierTo(82, 48, 74, 36)
          ..quadraticBezierTo(50, 12, 26, 36)
          ..close();
        canvas.drawPath(path, paint);
      case 'mono':
        // Moño alto centrado arriba de la cabeza.
        canvas.drawCircle(const Offset(50, 15.5), 11.5, paint);
        canvas.drawArc(
          const Rect.fromLTRB(40, 18, 60, 27),
          0,
          3.14,
          false,
          Paint()
            ..color = chalecoLima
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      case 'rizado':
        for (final Offset c in const <Offset>[
          Offset(26, 34),
          Offset(24, 46),
          Offset(26, 58),
          Offset(74, 34),
          Offset(76, 46),
          Offset(74, 58),
          Offset(34, 22),
          Offset(50, 19),
          Offset(66, 22),
        ]) {
          canvas.drawCircle(c, 10.5, paint);
        }
        canvas.drawCircle(const Offset(27, 64), 7, sombraPaint);
        canvas.drawCircle(const Offset(73, 64), 7, sombraPaint);
      default:
        break;
    }
  }

  void _pintarPeloFrontal(Canvas canvas, Color pelo, Color peloSombra) {
    final paint = Paint()..color = pelo;

    switch (config.peinado) {
      case 'rapado':
        final rapado = Path()
          ..moveTo(31, 41)
          ..quadraticBezierTo(32, 22, 50, 22)
          ..quadraticBezierTo(68, 22, 69, 41)
          ..quadraticBezierTo(65, 31, 50, 31)
          ..quadraticBezierTo(35, 31, 31, 41)
          ..close();
        canvas.drawPath(rapado, Paint()..color = pelo.withValues(alpha: 0.72));
      case 'corto':
        final corto = Path()
          ..moveTo(29.5, 44)
          ..quadraticBezierTo(28, 20, 50, 19)
          ..quadraticBezierTo(72, 20, 70.5, 44)
          ..quadraticBezierTo(67, 34, 62, 33)
          ..quadraticBezierTo(52, 37, 37, 33)
          ..quadraticBezierTo(33, 35, 29.5, 44)
          ..close();
        canvas.drawPath(corto, paint);
      case 'largo':
        final frente = Path()
          ..moveTo(29, 46)
          ..quadraticBezierTo(29, 19, 50, 19)
          ..quadraticBezierTo(71, 19, 71, 46)
          ..quadraticBezierTo(66, 33, 56, 32)
          ..quadraticBezierTo(45, 34, 34, 38)
          ..close();
        canvas.drawPath(frente, paint);
      case 'ondas':
        final ondas = Path()
          ..moveTo(28, 45)
          ..quadraticBezierTo(29, 18, 50, 18)
          ..quadraticBezierTo(71, 18, 72, 45)
          ..quadraticBezierTo(64, 32, 53, 33)
          ..quadraticBezierTo(43, 29, 34, 37)
          ..close();
        canvas.drawPath(ondas, paint);
      case 'mono':
        final recogido = Path()
          ..moveTo(30, 43)
          ..quadraticBezierTo(30, 20, 50, 20)
          ..quadraticBezierTo(70, 20, 70, 43)
          ..quadraticBezierTo(65, 32, 50, 31)
          ..quadraticBezierTo(35, 32, 30, 43)
          ..close();
        canvas.drawPath(recogido, paint);
      case 'rizado':
        for (final Offset c in const <Offset>[
          Offset(34, 29),
          Offset(44, 26),
          Offset(55, 26),
          Offset(65, 29),
        ]) {
          canvas.drawCircle(c, 8.2, paint);
        }
        canvas.drawArc(
          const Rect.fromLTRB(33, 22, 67, 38),
          3.4,
          2.6,
          false,
          Paint()
            ..color = peloSombra
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
    }
  }

  void _pintarLentes(Canvas canvas) {
    final lenteRelleno = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.24);
    final marco = Paint()
      ..color = const Color(0xFF1B2B23)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1;

    final izq = RRect.fromRectAndRadius(
      const Rect.fromLTRB(34.5, 43, 47.5, 52),
      const Radius.circular(3.5),
    );
    final der = RRect.fromRectAndRadius(
      const Rect.fromLTRB(52.5, 43, 65.5, 52),
      const Radius.circular(3.5),
    );

    canvas.drawRRect(izq, lenteRelleno);
    canvas.drawRRect(der, lenteRelleno);
    canvas.drawRRect(izq, marco);
    canvas.drawRRect(der, marco);

    // Puente y patillas.
    canvas.drawLine(const Offset(47.5, 46.8), const Offset(52.5, 46.8), marco);
    canvas.drawLine(const Offset(31, 46.5), const Offset(34.5, 46.5), marco);
    canvas.drawLine(const Offset(65.5, 46.5), const Offset(69, 46.5), marco);
  }

  @override
  bool shouldRepaint(EcoChoferAvatarPainter old) =>
      old.config != config ||
      old.fondo != fondo ||
      old.chalecoBase != chalecoBase ||
      old.chalecoLima != chalecoLima;
}
