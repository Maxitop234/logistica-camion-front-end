import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../features/navegacion/domain/geo.dart';
import '../../features/rutas/domain/estado_llenado.dart';
import '../../features/rutas/domain/ruta_activa.dart';
import '../config/mapa_config.dart';
import 'capa_teselas.dart';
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

/// Un marcador sobre el mapa de OpenStreetMap.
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
    this.seleccionado = false,
    this.punteado = false,
    this.tenue = false,
    this.onTap,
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

  /// Marcador más grande (p. ej. la siguiente parada o un camión).
  final bool destacado;

  /// Marcado en una selección múltiple: anillo grueso y un visto bueno.
  final bool seleccionado;

  /// Borde punteado: distingue lo que no está asignado sin depender del color.
  final bool punteado;

  /// Marcador pequeño y atenuado: se muestra pero no se puede usar.
  final bool tenue;

  /// Acción opcional al tocar o hacer clic en el marcador.
  final VoidCallback? onTap;
}

class _FlechaRuta {
  const _FlechaRuta({required this.punto, required this.anguloRad});

  final LatLng punto;
  final double anguloRad;
}

/// Centro de Temuco usado cuando el mapa no recibe puntos.
const LatLng _centroTemuco = LatLng(-38.7359, -72.5904);
const double _zoomInicial = 13.0;
const double _zoomPuntoUnico = 14.5;
const double _zoomMaximoEncuadre = 15.5;

/// Mapa interactivo con teselas de OpenStreetMap: muestra polilíneas de ruta
/// con flechas direccionales, marcadores, controles de zoom/encuadre/pantalla
/// completa y atribución obligatoria de OSM.
class EcoMap extends ConsumerStatefulWidget {
  const EcoMap({
    super.key,
    required this.marcadores,
    this.trazado = const <GeoPunto>[],
    this.trazadoReal = const <GeoPunto>[],
    this.trazadosTenues = const <List<GeoPunto>>[],
    this.capaRuta,
    this.marcadoresRuta = const <Marker>[],
    this.marcadorFijo,
    this.semanticLabel = 'Mapa de OpenStreetMap',
    this.mostrarFlechas = true,
    this.permitirPantallaCompleta = true,
    this.expandirAlto = false,
    this.onSalirPantallaCompleta,
    this.onMapTap,
    this.claveEncuadre,
  });

  final List<MapaMarcador> marcadores;

  /// Al cambiar este valor el mapa vuelve a encuadrar todos los marcadores
  /// (p. ej. al elegir otro sector en el mapa de flota).
  final Object? claveEncuadre;

  /// Recorrido planificado (polilínea) que se dibuja bajo los marcadores.
  final List<GeoPunto> trazado;

  /// Traza real recorrida por GPS (polilínea secundaria para contraste).
  final List<GeoPunto> trazadoReal;

  /// Tramos planificados que no se recorrieron (se dibujan en rojo tenue,
  /// debajo de la traza real).
  final List<List<GeoPunto>> trazadosTenues;

  /// Capa propia para dibujar la ruta (p. ej. `CapaRutaNavegacion`). Si se
  /// define, reemplaza la polilínea de [trazado] y sus flechas sueltas; el
  /// [trazado] solo se usa para encuadrar el mapa.
  final Widget? capaRuta;

  /// Marcadores ya armados que se dibujan encima de [marcadores] (paradas y
  /// camión con el mismo aspecto que la navegación).
  final List<Marker> marcadoresRuta;

  /// Referencia siempre visible (p. ej. la planta) que no altera el encuadre.
  final MapaMarcador? marcadorFijo;
  final String semanticLabel;
  final bool mostrarFlechas;
  final bool permitirPantallaCompleta;
  final bool expandirAlto;
  final VoidCallback? onSalirPantallaCompleta;

  /// Si se define, tocar cualquier lugar del mapa informa las coordenadas.
  final ValueChanged<GeoPunto>? onMapTap;

  @override
  ConsumerState<EcoMap> createState() => _EcoMapState();
}

class _EcoMapState extends ConsumerState<EcoMap> {
  final MapController _controller = MapController();
  final ValueNotifier<int> _cambios = ValueNotifier<int>(0);

  @override
  void didUpdateWidget(EcoMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _cambios.value++;
      }
    });
    final primerCargaMarcadores =
        oldWidget.marcadores.isEmpty && widget.marcadores.isNotEmpty;
    if (primerCargaMarcadores ||
        oldWidget.claveEncuadre != widget.claveEncuadre ||
        _trazadoCambio(oldWidget.trazado, widget.trazado) ||
        _trazadoCambio(oldWidget.trazadoReal, widget.trazadoReal)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _encuadrar();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _cambios.dispose();
    super.dispose();
  }

  // Datos listos para dibujar: sin coordenadas inválidas (no finitas o fuera
  // de rango) y con un tope de vértices y marcadores, para que un dato malo
  // nunca cuelgue el mapa.
  List<GeoPunto> get _trazado => lineaSegura(widget.trazado);

  List<GeoPunto> get _trazadoReal => lineaSegura(widget.trazadoReal);

  List<List<GeoPunto>> get _tenues => <List<GeoPunto>>[
    for (final List<GeoPunto> t in limitarCantidad(widget.trazadosTenues, 200))
      lineaSegura(t),
  ];

  List<MapaMarcador> get _marcadores => limitarCantidad(<MapaMarcador>[
    for (final MapaMarcador m in widget.marcadores)
      if (coordenadaValida(m.posicion)) m,
  ], maxMarcadoresMapa);

  List<Marker> get _marcadoresRuta => limitarCantidad(<Marker>[
    for (final Marker m in widget.marcadoresRuta)
      if (coordenadaValida(GeoPunto(m.point.latitude, m.point.longitude))) m,
  ], maxMarcadoresMapa);

  bool _trazadoCambio(List<GeoPunto> a, List<GeoPunto> b) {
    if (a.length != b.length) {
      return true;
    }
    if (a.isEmpty) {
      return false;
    }
    return a.first.latitud != b.first.latitud ||
        a.first.longitud != b.first.longitud ||
        a.last.latitud != b.last.latitud ||
        a.last.longitud != b.last.longitud;
  }

  List<LatLng> _puntosTotales() => <LatLng>[
    for (final MapaMarcador m in _marcadores)
      LatLng(m.posicion.latitud, m.posicion.longitud),
    for (final GeoPunto p in _trazado) LatLng(p.latitud, p.longitud),
    for (final GeoPunto p in _trazadoReal) LatLng(p.latitud, p.longitud),
  ];

  CameraFit? _cameraFitPara(List<LatLng> puntos) {
    if (puntos.isEmpty) {
      return null;
    }
    final bounds = LatLngBounds.fromPoints(puntos);
    final sinExtension =
        (bounds.north - bounds.south).abs() < 1e-6 &&
        (bounds.east - bounds.west).abs() < 1e-6;
    if (sinExtension) {
      return null;
    }
    return CameraFit.bounds(
      bounds: bounds,
      padding: const EdgeInsets.fromLTRB(40, 40, 72, 56),
      maxZoom: _zoomMaximoEncuadre,
    );
  }

  void _encuadrar() {
    final puntos = _puntosTotales();
    final fit = _cameraFitPara(puntos);
    if (fit != null) {
      _controller.fitCamera(fit);
    } else if (puntos.isNotEmpty) {
      _controller.move(puntos.first, _zoomPuntoUnico);
    } else {
      _controller.move(_centroTemuco, _zoomInicial);
    }
  }

  void _cambiarZoom(double delta, {Offset? focoLocal}) {
    final camara = _controller.camera;
    final nuevoZoom = (camara.zoom + delta).clamp(
      MapaConfig.zoomMinimo,
      MapaConfig.zoomMaximo,
    );
    if (nuevoZoom == camara.zoom) {
      return;
    }
    if (focoLocal == null) {
      _controller.move(camara.center, nuevoZoom);
      return;
    }
    // Mantiene bajo el cursor el punto geográfico al acercar o alejar.
    final puntoBajoCursor = camara.screenOffsetToLatLng(focoLocal);
    final mundoBajoCursor = camara.projectAtZoom(puntoBajoCursor, nuevoZoom);
    final centroPantalla = Offset(
      camara.nonRotatedSize.width / 2,
      camara.nonRotatedSize.height / 2,
    );
    final nuevoCentro = camara.unprojectAtZoom(
      mundoBajoCursor - (focoLocal - centroPantalla),
      nuevoZoom,
    );
    _controller.move(nuevoCentro, nuevoZoom);
  }

  /// Intercepta la rueda del mouse sobre el mapa para que haga zoom sin
  /// desplazar el `SingleChildScrollView` padre: hacia adelante (`dy < 0`)
  /// acerca y hacia atrás (`dy > 0`) aleja.
  void _manejarRueda(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (
      PointerSignalEvent _,
    ) {
      if (!mounted) {
        return;
      }
      final paso = (event.scrollDelta.dy.abs() * 0.006).clamp(0.25, 1.0);
      final delta = event.scrollDelta.dy < 0 ? paso : -paso;
      _cambiarZoom(delta, focoLocal: event.localPosition);
    });
  }

  Future<void> _abrirPantallaCompleta() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (BuildContext ctx) => Scaffold(
          appBar: AppBar(
            title: Text(widget.semanticLabel),
            leading: IconButton(
              tooltip: 'Salir de pantalla completa',
              icon: const Icon(Icons.fullscreen_exit_rounded),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ),
          body: SafeArea(
            top: false,
            child: ValueListenableBuilder<int>(
              valueListenable: _cambios,
              builder: (BuildContext _, int _, Widget? _) => EcoMap(
                marcadores: widget.marcadores,
                trazado: widget.trazado,
                trazadoReal: widget.trazadoReal,
                trazadosTenues: widget.trazadosTenues,
                capaRuta: widget.capaRuta,
                marcadoresRuta: widget.marcadoresRuta,
                marcadorFijo: widget.marcadorFijo,
                semanticLabel: widget.semanticLabel,
                mostrarFlechas: widget.mostrarFlechas,
                permitirPantallaCompleta: false,
                expandirAlto: true,
                onSalirPantallaCompleta: () => Navigator.of(ctx).pop(),
                onMapTap: widget.onMapTap,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Calcula flechas direccionales espaciadas a lo largo de la polilínea con su
  /// rumbo geográfico (en radianes, 0 = Norte).
  List<_FlechaRuta> _calcularFlechas() {
    if (!widget.mostrarFlechas ||
        widget.capaRuta != null ||
        _trazado.length < 2) {
      return const <_FlechaRuta>[];
    }
    final pts = _trazado;
    var largoTotal = 0.0;
    for (var i = 0; i < pts.length - 1; i++) {
      largoTotal += _distanciaGrados(pts[i], pts[i + 1]);
    }
    if (largoTotal < 0.0008) {
      return const <_FlechaRuta>[];
    }
    // Entre 5 y 14 flechas distribuidas equitativamente sobre la ruta.
    final cantidad = (largoTotal / 0.005).round().clamp(5, 14);
    final paso = largoTotal / (cantidad + 1);
    final flechas = <_FlechaRuta>[];
    var objetivo = paso;
    var acumulado = 0.0;

    for (var i = 0; i < pts.length - 1 && flechas.length < cantidad; i++) {
      final a = pts[i];
      final b = pts[i + 1];
      final seg = _distanciaGrados(a, b);
      if (seg <= 1e-9) {
        continue;
      }
      final angulo = _rumboRad(a, b);
      while (acumulado + seg >= objetivo && flechas.length < cantidad) {
        final t = (objetivo - acumulado) / seg;
        flechas.add(
          _FlechaRuta(
            punto: LatLng(
              a.latitud + (b.latitud - a.latitud) * t,
              a.longitud + (b.longitud - a.longitud) * t,
            ),
            anguloRad: angulo,
          ),
        );
        objetivo += paso;
      }
      acumulado += seg;
    }
    return flechas;
  }

  double _distanciaGrados(GeoPunto a, GeoPunto b) {
    final cosLat = math.cos((a.latitud + b.latitud) / 2 * math.pi / 180);
    final dx = (b.longitud - a.longitud) * cosLat;
    final dy = b.latitud - a.latitud;
    return math.sqrt(dx * dx + dy * dy);
  }

  double _rumboRad(GeoPunto a, GeoPunto b) {
    final cosLat = math.cos((a.latitud + b.latitud) / 2 * math.pi / 180);
    final dx = (b.longitud - a.longitud) * cosLat;
    final dy = b.latitud - a.latitud;
    return math.atan2(dx, dy);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final puntos = _puntosTotales();
    final fitInicial = _cameraFitPara(puntos);
    final centroInicial = puntos.isEmpty ? _centroTemuco : puntos.first;
    final zoomInicial = puntos.isEmpty ? _zoomInicial : _zoomPuntoUnico;
    final flechas = _calcularFlechas();

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ancho = constraints.maxWidth;
        final alto = widget.expandirAlto && constraints.hasBoundedHeight
            ? constraints.maxHeight
            : (ancho * 0.6).clamp(260.0, 420.0);
        final radio = widget.expandirAlto ? 0.0 : 18.0;
        return Semantics(
          label: widget.semanticLabel,
          container: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radio),
            child: SizedBox(
              width: ancho,
              height: alto,
              child: Stack(
                children: <Widget>[
                  FlutterMap(
                    mapController: _controller,
                    options: MapOptions(
                      initialCenter: centroInicial,
                      initialZoom: zoomInicial,
                      initialCameraFit: fitInicial,
                      minZoom: MapaConfig.zoomMinimo,
                      maxZoom: MapaConfig.zoomMaximo,
                      cameraConstraint: MapaConfig.restriccion,
                      backgroundColor: scheme.surfaceContainerHighest,
                      onTap: widget.onMapTap == null
                          ? null
                          : (TapPosition _, LatLng punto) => widget.onMapTap!(
                              GeoPunto(punto.latitude, punto.longitude),
                            ),
                      // La rueda del mouse la gestiona `_manejarRueda` para
                      // bloquear el scroll padre y hacer zoom bajo el cursor.
                      interactionOptions: const InteractionOptions(
                        flags:
                            InteractiveFlag.drag |
                            InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom |
                            InteractiveFlag.doubleTapDragZoom,
                      ),
                    ),
                    children: <Widget>[
                      const CapaTeselas(),
                      ?widget.capaRuta,
                      if ((widget.capaRuta == null && _trazado.length >= 2) ||
                          _trazadoReal.length >= 2 ||
                          _tenues.isNotEmpty)
                        PolylineLayer(
                          polylines: <Polyline>[
                            for (final List<GeoPunto> t in _tenues)
                              Polyline(
                                points: <LatLng>[
                                  for (final GeoPunto p in t)
                                    LatLng(p.latitud, p.longitud),
                                ],
                                strokeWidth: 5,
                                color: scheme.error.withValues(alpha: 0.4),
                              ),
                            if (widget.capaRuta == null && _trazado.length >= 2)
                              Polyline(
                                points: <LatLng>[
                                  for (final GeoPunto p in _trazado)
                                    LatLng(p.latitud, p.longitud),
                                ],
                                strokeWidth: 4.5,
                                color: scheme.primary,
                                borderStrokeWidth: 2.5,
                                borderColor: eco.hero,
                              ),
                            if (_trazadoReal.length >= 2)
                              Polyline(
                                points: <LatLng>[
                                  for (final GeoPunto p in _trazadoReal)
                                    LatLng(p.latitud, p.longitud),
                                ],
                                strokeWidth: 4.5,
                                color: eco.info,
                                borderStrokeWidth: 2.0,
                                borderColor: scheme.surface,
                              ),
                          ],
                        ),
                      if (flechas.isNotEmpty)
                        MarkerLayer(
                          markers: <Marker>[
                            for (final _FlechaRuta f in flechas)
                              Marker(
                                point: f.punto,
                                width: 22,
                                height: 22,
                                child: IgnorePointer(
                                  child: ExcludeSemantics(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: scheme.surface.withValues(
                                          alpha: 0.92,
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: scheme.primary,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Center(
                                        child: Transform.rotate(
                                          angle: f.anguloRad,
                                          child: Icon(
                                            Icons.navigation_rounded,
                                            size: 13,
                                            color: scheme.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      MarkerLayer(
                        markers: <Marker>[
                          if (widget.marcadorFijo case final MapaMarcador f)
                            _marcador(f),
                          for (final MapaMarcador m in _marcadores)
                            _marcador(m),
                          ..._marcadoresRuta,
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: _ControlesMapa(
                      onAcercar: () => _cambiarZoom(1),
                      onAlejar: () => _cambiarZoom(-1),
                      onCentrar: _encuadrar,
                      onPantallaCompleta: widget.permitirPantallaCompleta
                          ? _abrirPantallaCompleta
                          : widget.onSalirPantallaCompleta,
                      enPantallaCompleta: !widget.permitirPantallaCompleta,
                    ),
                  ),
                  const Positioned(
                    left: 10,
                    bottom: 10,
                    child: AtribucionMapa(),
                  ),
                  // Capa translúcida arriba en el Stack: entra primera en el
                  // hit-test para ganar el PointerScrollEvent antes que
                  // FlutterMap y el SingleChildScrollView padre, dejando pasar
                  // todos los clics, arrastres y tooltips hacia abajo.
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerSignal: _manejarRueda,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Marker _marcador(MapaMarcador m) {
    final lado = m.destacado ? 40.0 : (m.tenue ? 22.0 : 32.0);
    final relleno = DecoratedBox(
      decoration: BoxDecoration(
        color: m.fondo,
        shape: BoxShape.circle,
        border: m.punteado
            ? null
            : Border.all(color: m.borde, width: m.destacado ? 3 : 2),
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
    );
    final base = m.punteado
        ? CustomPaint(foregroundPainter: BordePunteado(m.borde), child: relleno)
        : relleno;
    final circulo = m.tenue ? Opacity(opacity: 0.65, child: base) : base;
    // El anillo y el ícono distinguen lo seleccionado sin depender del color.
    final scheme = Theme.of(context).colorScheme;
    final contenido = !m.seleccionado
        ? circulo
        : Stack(
            fit: StackFit.expand,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: circulo,
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primary,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          );
    final interactivo = m.onTap == null
        ? contenido
        : MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: m.onTap,
              child: contenido,
            ),
          );
    return Marker(
      point: LatLng(m.posicion.latitud, m.posicion.longitud),
      width: lado,
      height: lado,
      child: Tooltip(
        message: m.descripcion,
        child: Semantics(
          button: m.onTap != null,
          label: m.descripcion,
          child: interactivo,
        ),
      ),
    );
  }
}

/// Contorno circular de trazos.
class BordePunteado extends CustomPainter {
  const BordePunteado(this.color);

  final Color color;

  static const int _trazos = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final pintura = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final area = (Offset.zero & size).deflate(1.25);
    const paso = 2 * math.pi / _trazos;
    for (var i = 0; i < _trazos; i++) {
      canvas.drawArc(area, i * paso, paso * 0.55, false, pintura);
    }
  }

  @override
  bool shouldRepaint(BordePunteado oldDelegate) => oldDelegate.color != color;
}

/// Botones de acercar, alejar, encuadrar y pantalla completa (>= 48×48 px).
class _ControlesMapa extends StatelessWidget {
  const _ControlesMapa({
    required this.onAcercar,
    required this.onAlejar,
    required this.onCentrar,
    this.onPantallaCompleta,
    this.enPantallaCompleta = false,
  });

  final VoidCallback onAcercar;
  final VoidCallback onAlejar;
  final VoidCallback onCentrar;
  final VoidCallback? onPantallaCompleta;
  final bool enPantallaCompleta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final estilo = IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      tapTargetSize: MaterialTapTargetSize.padded,
      foregroundColor: scheme.onSurface,
    );
    return SizedBox(
      width: 48,
      child: Material(
        color: scheme.surface.withValues(alpha: 0.92),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IconButton(
              tooltip: 'Acercar mapa',
              style: estilo,
              icon: const Icon(Icons.add_rounded),
              onPressed: onAcercar,
            ),
            Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
            IconButton(
              tooltip: 'Alejar mapa',
              style: estilo,
              icon: const Icon(Icons.remove_rounded),
              onPressed: onAlejar,
            ),
            Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
            IconButton(
              tooltip: 'Centrar mapa',
              style: estilo,
              icon: const Icon(Icons.center_focus_strong_rounded),
              onPressed: onCentrar,
            ),
            if (onPantallaCompleta != null) ...<Widget>[
              Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
              IconButton(
                tooltip: enPantallaCompleta
                    ? 'Salir de pantalla completa'
                    : 'Pantalla completa',
                style: estilo,
                icon: Icon(
                  enPantallaCompleta
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                ),
                onPressed: onPantallaCompleta,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Leyenda de los estados de llenado (más elementos extra al inicio).
///
/// Con [paraChofer] solo muestra Alto y Lleno, más Medio con la nota de que
/// no entra en la ruta de hoy; el administrador conserva la leyenda completa.
class LeyendaLlenado extends StatelessWidget {
  const LeyendaLlenado({
    super.key,
    this.extras = const <Widget>[],
    this.paraChofer = false,
  });

  final List<Widget> extras;
  final bool paraChofer;

  @override
  Widget build(BuildContext context) {
    final estados = paraChofer
        ? const <EstadoLlenado>[
            EstadoLlenado.alto,
            EstadoLlenado.lleno,
            EstadoLlenado.medio,
          ]
        : EstadoLlenado.values;
    return Wrap(
      alignment: paraChofer ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        ...extras,
        for (final EstadoLlenado e in estados) EstadoLlenadoBadge(estado: e),
        if (paraChofer)
          Text(
            'Medio: no incluido en la ruta de hoy',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
