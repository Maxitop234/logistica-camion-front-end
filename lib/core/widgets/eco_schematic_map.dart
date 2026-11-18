import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../features/rutas/domain/estado_llenado.dart';
import '../../features/rutas/domain/ruta_activa.dart';
import '../theme/eco_colors.dart';

/// Par de colores (fondo / texto) y color de borde para un estado de llenado.
/// Todos salen del tema, así cumplen el contraste en claro y oscuro.
({Color fondo, Color texto, Color borde}) coloresLlenado(
  BuildContext context,
  EstadoLlenado estado,
) {
  final scheme = Theme.of(context).colorScheme;
  final eco = context.eco;
  return switch (estado) {
    EstadoLlenado.vacio => (
      fondo: eco.exitoContenedor,
      texto: eco.onExitoContenedor,
      borde: eco.exito,
    ),
    EstadoLlenado.bajo => (
      fondo: scheme.secondaryContainer,
      texto: scheme.onSecondaryContainer,
      borde: scheme.secondary,
    ),
    EstadoLlenado.medio => (
      fondo: scheme.tertiaryContainer,
      texto: scheme.onTertiaryContainer,
      borde: scheme.tertiary,
    ),
    EstadoLlenado.alto => (
      fondo: eco.pendienteContenedor,
      texto: eco.onPendienteContenedor,
      borde: eco.pendiente,
    ),
    EstadoLlenado.lleno => (
      fondo: scheme.errorContainer,
      texto: scheme.onErrorContainer,
      borde: scheme.error,
    ),
  };
}

/// Insignia con el estado de llenado (color y texto).
class EstadoLlenadoBadge extends StatelessWidget {
  const EstadoLlenadoBadge({super.key, required this.estado, this.sufijo});

  final EstadoLlenado estado;

  /// Texto adicional, por ejemplo el porcentaje (`"· 92 %"`).
  final String? sufijo;

  @override
  Widget build(BuildContext context) {
    final c = coloresLlenado(context, estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        sufijo == null ? estado.etiqueta : '${estado.etiqueta} $sufijo',
        style: TextStyle(
          color: c.texto,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

/// Un marcador del mapa esquemático.
class MapaMarcador {
  const MapaMarcador({
    required this.posicion,
    required this.descripcion,
    required this.fondo,
    required this.texto,
    required this.borde,
    this.icono,
    this.etiqueta,
    this.destacado = false,
  });

  final GeoPunto posicion;

  /// Texto del tooltip y de lectores de pantalla.
  final String descripcion;
  final Color fondo;
  final Color texto;
  final Color borde;

  /// Ícono dentro del marcador (p. ej. camión) o, si es null, [etiqueta].
  final IconData? icono;

  /// Texto corto dentro del marcador (p. ej. número de parada).
  final String? etiqueta;

  /// Marcador más grande (p. ej. la siguiente parada).
  final bool destacado;
}

/// Contorno aproximado del río Cautín entre Temuco y Padre Las Casas, solo
/// como referencia visual del mapa esquemático.
const List<GeoPunto> _rioCautin = <GeoPunto>[
  GeoPunto(-38.7440, -72.5300),
  GeoPunto(-38.7505, -72.5560),
  GeoPunto(-38.7545, -72.5760),
  GeoPunto(-38.7560, -72.5960),
  GeoPunto(-38.7600, -72.6150),
  GeoPunto(-38.7655, -72.6380),
  GeoPunto(-38.7700, -72.6700),
];

/// Mapa esquemático sin teselas ni API key: dibuja un fondo de calles, el río
/// Cautín, el trazado de la ruta y los marcadores proyectados sobre el área que
/// los contiene. Representa visualmente lo que en producción mostraría
/// `google_maps_flutter`.
class EcoSchematicMap extends StatelessWidget {
  const EcoSchematicMap({
    super.key,
    required this.marcadores,
    this.trazado = const <GeoPunto>[],
    this.semanticLabel = 'Mapa esquemático',
  });

  final List<MapaMarcador> marcadores;

  /// Recorrido planificado (polilínea) que se dibuja bajo los marcadores.
  final List<GeoPunto> trazado;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ancho = constraints.maxWidth;
        final alto = (ancho * 0.6).clamp(240.0, 420.0);
        final proyeccion = _Proyeccion.ajustada(<GeoPunto>[
          for (final MapaMarcador m in marcadores) m.posicion,
          ...trazado,
        ], Size(ancho, alto));
        return Semantics(
          label: semanticLabel,
          container: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: ancho,
              height: alto,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _MapaPainter(
                          proyeccion: proyeccion,
                          trazado: trazado,
                          tierra: scheme.surfaceContainerHighest,
                          calles: scheme.outlineVariant,
                          rio: scheme.secondaryContainer,
                          rioBorde: scheme.secondary,
                          ruta: scheme.primary,
                          rutaBorde: eco.hero,
                        ),
                      ),
                    ),
                  ),
                  for (final MapaMarcador m in marcadores)
                    _posicionado(proyeccion.aPantalla(m.posicion), m),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _posicionado(Offset centro, MapaMarcador m) {
    final lado = m.destacado ? 40.0 : 32.0;
    return Positioned(
      left: centro.dx - lado / 2,
      top: centro.dy - lado / 2,
      width: lado,
      height: lado,
      child: Tooltip(
        message: m.descripcion,
        child: Semantics(
          label: m.descripcion,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: m.fondo,
              shape: BoxShape.circle,
              border: Border.all(color: m.borde, width: m.destacado ? 3 : 2),
            ),
            child: Center(
              child: m.icono != null
                  ? Icon(m.icono, size: lado * 0.55, color: m.texto)
                  : ExcludeSemantics(
                      child: Text(
                        m.etiqueta ?? '',
                        style: TextStyle(
                          color: m.texto,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Proyección equirectangular simple (suficiente para una ciudad) que encaja
/// los puntos dentro del tamaño disponible, con margen y sin deformar.
class _Proyeccion {
  const _Proyeccion({
    required this.origen,
    required this.escala,
    required this.desplazamiento,
    required this.cosLat,
  });

  factory _Proyeccion.ajustada(List<GeoPunto> puntos, Size size) {
    // Centro de Temuco si no hay datos.
    final base = puntos.isEmpty
        ? const <GeoPunto>[GeoPunto(-38.7359, -72.5904)]
        : puntos;
    var minLat = base.first.latitud;
    var maxLat = minLat;
    var minLng = base.first.longitud;
    var maxLng = minLng;
    for (final GeoPunto p in base) {
      minLat = math.min(minLat, p.latitud);
      maxLat = math.max(maxLat, p.latitud);
      minLng = math.min(minLng, p.longitud);
      maxLng = math.max(maxLng, p.longitud);
    }
    final cosLat = math.cos((minLat + maxLat) / 2 * math.pi / 180);
    // Extensión mínima (~1,5 km) para que pocos puntos no queden encimados.
    const minSpan = 0.014;
    final spanX = math.max((maxLng - minLng) * cosLat, minSpan);
    final spanY = math.max(maxLat - minLat, minSpan);
    const margen = 34.0;
    final escala = math.min(
      (size.width - margen * 2) / spanX,
      (size.height - margen * 2) / spanY,
    );
    final centroLng = (minLng + maxLng) / 2;
    final centroLat = (minLat + maxLat) / 2;
    return _Proyeccion(
      origen: GeoPunto(centroLat, centroLng),
      escala: escala,
      desplazamiento: Offset(size.width / 2, size.height / 2),
      cosLat: cosLat,
    );
  }

  final GeoPunto origen;
  final double escala;
  final Offset desplazamiento;
  final double cosLat;

  Offset aPantalla(GeoPunto p) => Offset(
    desplazamiento.dx + (p.longitud - origen.longitud) * cosLat * escala,
    desplazamiento.dy - (p.latitud - origen.latitud) * escala,
  );
}

class _MapaPainter extends CustomPainter {
  const _MapaPainter({
    required this.proyeccion,
    required this.trazado,
    required this.tierra,
    required this.calles,
    required this.rio,
    required this.rioBorde,
    required this.ruta,
    required this.rutaBorde,
  });

  final _Proyeccion proyeccion;
  final List<GeoPunto> trazado;
  final Color tierra;
  final Color calles;
  final Color rio;
  final Color rioBorde;
  final Color ruta;
  final Color rutaBorde;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = tierra);

    // Cuadrícula de calles (decorativa, cada ~400 m).
    final pCalles = Paint()
      ..color = calles.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    final paso = math.max(proyeccion.escala * 0.0036, 18.0);
    for (
      var x = proyeccion.desplazamiento.dx % paso;
      x < size.width;
      x += paso
    ) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), pCalles);
    }
    for (
      var y = proyeccion.desplazamiento.dy % paso;
      y < size.height;
      y += paso
    ) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), pCalles);
    }

    // Río Cautín.
    final rioPath = _camino(_rioCautin);
    canvas.drawPath(
      rioPath,
      Paint()
        ..color = rioBorde.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      rioPath,
      Paint()
        ..color = rio
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Trazado de la ruta.
    if (trazado.length >= 2) {
      final camino = _camino(trazado);
      canvas.drawPath(
        camino,
        Paint()
          ..color = rutaBorde
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        camino,
        Paint()
          ..color = ruta
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  Path _camino(List<GeoPunto> puntos) {
    final path = Path();
    for (var i = 0; i < puntos.length; i++) {
      final o = proyeccion.aPantalla(puntos[i]);
      if (i == 0) {
        path.moveTo(o.dx, o.dy);
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(_MapaPainter old) =>
      old.trazado != trazado ||
      old.proyeccion.escala != proyeccion.escala ||
      old.proyeccion.origen != proyeccion.origen ||
      old.tierra != tierra ||
      old.ruta != ruta;
}

/// Leyenda de los estados de llenado (más elementos extra al inicio).
class LeyendaLlenado extends StatelessWidget {
  const LeyendaLlenado({super.key, this.extras = const <Widget>[]});

  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        ...extras,
        for (final EstadoLlenado e in EstadoLlenado.values)
          EstadoLlenadoBadge(estado: e),
      ],
    );
  }
}
