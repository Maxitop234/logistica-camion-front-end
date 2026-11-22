import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show MapCamera;
import 'package:latlong2/latlong.dart' show LatLng;

import '../../rutas/domain/ruta_activa.dart';
import '../domain/geo.dart';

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

  /// Flechas máximas por línea y cuadro.
  static const int maxFlechas = 300;

  /// Pasos máximos del recorrido de flechas o trazos por línea y cuadro (las
  /// que caen fuera de pantalla también cuentan).
  static const int maxPasos = 20000;

  /// Margen alrededor de la pantalla en que todavía se dibujan flechas.
  static const double margenVisible = 24;

  /// Flechas dibujadas en el último [paint] (para pruebas).
  int flechasDibujadas = 0;

  List<Offset> _proyectar(List<GeoPunto> puntos) {
    final r = <Offset>[];
    for (final GeoPunto p in lineaSegura(puntos)) {
      final o = camara.latLngToScreenOffset(LatLng(p.latitud, p.longitud));
      if (!o.isFinite) {
        continue;
      }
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

  /// Dibuja chevrons cada [separacionFlechas] px a lo largo de [pts], solo
  /// dentro de [visible] y con un máximo de [maxFlechas]. Los segmentos que no
  /// tocan la pantalla se saltan sin recorrerlos.
  void _flechas(
    Canvas canvas,
    List<Offset> pts,
    Rect visible,
    Color color,
    double escala,
    double fase,
  ) {
    const sep = separacionFlechas;
    final trazo = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * escala
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final chevron = Path()
      ..moveTo(-4.5 * escala, -5.5 * escala)
      ..lineTo(3 * escala, 0)
      ..lineTo(-4.5 * escala, 5.5 * escala);
    final f = fase.isFinite ? fase.clamp(0.0, 1.0) : 0.0;
    var pendiente = f * sep;
    var dibujadas = 0;
    var pasos = 0;
    for (var i = 0; i < pts.length - 1; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final largo = (b - a).distance;
      if (!largo.isFinite || largo <= 0) {
        continue;
      }
      if (!Rect.fromPoints(a, b).inflate(1).overlaps(visible)) {
        // Avanza la fase como si se hubieran dibujado, sin iterar.
        if (pendiente < largo) {
          pendiente += ((largo - pendiente) / sep).ceilToDouble() * sep;
        }
        pendiente -= largo;
        continue;
      }
      final dir = (b - a) / largo;
      final ang = math.atan2(dir.dy, dir.dx);
      // Tramo del segmento que cae sobre la pantalla: se salta directo a él.
      var desde = double.infinity;
      var hasta = double.negativeInfinity;
      for (final Offset esquina in <Offset>[
        visible.topLeft,
        visible.topRight,
        visible.bottomLeft,
        visible.bottomRight,
      ]) {
        final t = (esquina.dx - a.dx) * dir.dx + (esquina.dy - a.dy) * dir.dy;
        desde = math.min(desde, t);
        hasta = math.max(hasta, t);
      }
      if (pendiente < desde) {
        pendiente += ((desde - pendiente) / sep).floorToDouble() * sep;
      }
      final limite = math.min(largo, hasta + sep);
      while (pendiente < limite) {
        if (++pasos > maxPasos || dibujadas >= maxFlechas) {
          flechasDibujadas += dibujadas;
          return;
        }
        final c = a + dir * pendiente;
        if (visible.contains(c)) {
          canvas
            ..save()
            ..translate(c.dx, c.dy)
            ..rotate(ang)
            ..drawPath(chevron, trazo)
            ..restore();
          dibujadas++;
        }
        pendiente += sep;
      }
      if (pendiente < largo) {
        pendiente += ((largo - pendiente) / sep).ceilToDouble() * sep;
      }
      pendiente -= largo;
    }
    flechasDibujadas += dibujadas;
  }

  @override
  void paint(Canvas canvas, Size size) {
    flechasDibujadas = 0;
    if (!size.isFinite || size.isEmpty) {
      return;
    }
    canvas.clipRect(Offset.zero & size);
    final visible = (Offset.zero & size).inflate(margenVisible);

    if (planificada.length >= 2) {
      final pts = desplazar(_proyectar(planificada), desplazamientoDerecha);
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
        _flechas(
          canvas,
          pts,
          visible,
          colorBorde.withValues(alpha: 0.75),
          0.8,
          0,
        );
      }
    }

    if (activa.length >= 2) {
      final pts = desplazar(_proyectar(activa), desplazamientoDerecha);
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
        _flechas(canvas, pts, visible, colorBorde, 1.2, _fase.value);
      }
    }

    if (accesoAPie.length >= 2) {
      final pts = _proyectar(accesoAPie);
      if (pts.length >= 2) {
        final linea = Paint()
          ..color = colorActivo
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        // Punteado de 8 px cada 16 px, con un tope de trazos por cuadro.
        final path = _camino(pts);
        var trazos = 0;
        for (final ui.PathMetric m in path.computeMetrics()) {
          if (!m.length.isFinite) {
            continue;
          }
          var d = 0.0;
          while (d < m.length && trazos++ < maxPasos) {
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
