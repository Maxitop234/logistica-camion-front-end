import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show MapCamera;
import 'package:latlong2/latlong.dart' show LatLng;

import '../../rutas/domain/ruta_activa.dart';

/// Capa de `flutter_map` que dibuja la ruta con dirección clara:
/// - la ruta planificada completa, tenue y corrida un poco a la derecha del
///   sentido de avance (así la ida y la vuelta por la misma calle no se
///   tapan);
/// - el tramo activo (de la posición del camión a la próxima parada), grueso
///   y brillante;
/// - flechas (chevrons) continuas que se desplazan en el sentido de avance;
/// - el último tramo a pie, punteado.
class CapaRutaNavegacion extends StatefulWidget {
  const CapaRutaNavegacion({
    super.key,
    required this.planificada,
    required this.activa,
    required this.colorActivo,
    required this.colorTenue,
    required this.colorBorde,
    this.accesoAPie = const <GeoPunto>[],
    this.animar = true,
  });

  final List<GeoPunto> planificada;
  final List<GeoPunto> activa;
  final List<GeoPunto> accesoAPie;
  final Color colorActivo;
  final Color colorTenue;
  final Color colorBorde;
  final bool animar;

  @override
  State<CapaRutaNavegacion> createState() => _CapaRutaNavegacionState();
}

class _CapaRutaNavegacionState extends State<CapaRutaNavegacion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fase = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void initState() {
    super.initState();
    _sincronizar();
  }

  @override
  void didUpdateWidget(CapaRutaNavegacion old) {
    super.didUpdateWidget(old);
    _sincronizar();
  }

  void _sincronizar() {
    if (widget.animar && widget.activa.length >= 2) {
      if (!_fase.isAnimating) {
        _fase.repeat();
      }
    } else {
      _fase.stop();
    }
  }

  @override
  void dispose() {
    _fase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camara = MapCamera.of(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: PintorRutaNavegacion(
              camara: camara,
              planificada: widget.planificada,
              activa: widget.activa,
              accesoAPie: widget.accesoAPie,
              colorActivo: widget.colorActivo,
              colorTenue: widget.colorTenue,
              colorBorde: widget.colorBorde,
              fase: _fase,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pinta la ruta en coordenadas de pantalla (ver [CapaRutaNavegacion]).
class PintorRutaNavegacion extends CustomPainter {
  PintorRutaNavegacion({
    required this.camara,
    required this.planificada,
    required this.activa,
    required this.accesoAPie,
    required this.colorActivo,
    required this.colorTenue,
    required this.colorBorde,
    required Animation<double> fase,
  }) : _fase = fase,
       super(repaint: fase);

  final MapCamera camara;
  final List<GeoPunto> planificada;
  final List<GeoPunto> activa;
  final List<GeoPunto> accesoAPie;
  final Color colorActivo;
  final Color colorTenue;
  final Color colorBorde;
  final Animation<double> _fase;

  /// Separación entre flechas, en píxeles.
  static const double separacionFlechas = 54;

  /// Cuánto se corre la línea hacia la derecha del avance, en píxeles.
  static const double desplazamientoDerecha = 4;

  List<Offset> _proyectar(List<GeoPunto> puntos, Size size) {
    final r = <Offset>[];
    for (final GeoPunto p in puntos) {
      final o = camara.latLngToScreenOffset(LatLng(p.latitud, p.longitud));
      if (r.isEmpty || (o - r.last).distanceSquared > 1) {
        r.add(o);
      }
    }
    return r;
  }

  /// Corre cada vértice [d] píxeles hacia la derecha del sentido de avance.
  List<Offset> desplazar(List<Offset> pts, double d) {
    if (pts.length < 2) {
      return pts;
    }
    final r = <Offset>[];
    for (var i = 0; i < pts.length; i++) {
      final a = pts[math.max(i - 1, 0)];
      final b = pts[math.min(i + 1, pts.length - 1)];
      final v = b - a;
      final n = v.distance;
      r.add(n == 0 ? pts[i] : pts[i] + Offset(-v.dy, v.dx) / n * d);
    }
    return r;
  }

  Path _camino(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    return path;
  }

  void _flechas(
    Canvas canvas,
    List<Offset> pts,
    Color color,
    double escala,
    double fase,
  ) {
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * escala
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    var pendiente = fase * separacionFlechas;
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final largo = (b - a).distance;
      if (largo == 0) {
        continue;
      }
      final dir = (b - a) / largo;
      final ang = math.atan2(dir.dy, dir.dx);
      while (pendiente < largo) {
        final c = a + dir * pendiente;
        canvas
          ..save()
          ..translate(c.dx, c.dy)
          ..rotate(ang);
        final chevron = Path()
          ..moveTo(-4.5 * escala, -5.5 * escala)
          ..lineTo(3 * escala, 0)
          ..lineTo(-4.5 * escala, 5.5 * escala);
        canvas
          ..drawPath(chevron, trazo)
          ..restore();
        pendiente += separacionFlechas;
      }
      pendiente -= largo;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);

    if (planificada.length >= 2) {
      final pts = desplazar(
        _proyectar(planificada, size),
        desplazamientoDerecha,
      );
      if (pts.length >= 2) {
        canvas.drawPath(
          _camino(pts),
          Paint()
            ..color = colorTenue.withValues(alpha: 0.42)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
        _flechas(canvas, pts, colorBorde.withValues(alpha: 0.75), 0.8, 0);
      }
    }

    if (activa.length >= 2) {
      final pts = desplazar(_proyectar(activa, size), desplazamientoDerecha);
      if (pts.length >= 2) {
        final camino = _camino(pts);
        canvas
          ..drawPath(
            camino,
            Paint()
              ..color = colorBorde
              ..style = PaintingStyle.stroke
              ..strokeWidth = 14
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          )
          ..drawPath(
            camino,
            Paint()
              ..color = colorActivo
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
        _flechas(canvas, pts, colorBorde, 1.2, _fase.value);
      }
    }

    if (accesoAPie.length >= 2) {
      final pts = _proyectar(accesoAPie, size);
      if (pts.length >= 2) {
        final linea = Paint()
          ..color = colorActivo
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        final path = _camino(pts);
        for (final ui.PathMetric m in path.computeMetrics()) {
          var d = 0.0;
          while (d < m.length) {
            canvas.drawPath(m.extractPath(d, math.min(d + 8, m.length)), linea);
            d += 16;
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(PintorRutaNavegacion old) =>
      old.camara != camara ||
      !identical(old.planificada, planificada) ||
      !identical(old.activa, activa) ||
      !identical(old.accesoAPie, accesoAPie) ||
      old.colorActivo != colorActivo;
}
