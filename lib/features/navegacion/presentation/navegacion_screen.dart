import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_map.dart' show tileBuilderModoOscuro;
import '../../driver/application/ruta_activa_notifier.dart';
import '../../rutas/domain/polyline.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/navegacion_notifier.dart';
import '../application/simulador_notifier.dart';
import '../domain/geo.dart';
import '../domain/google_maps_url.dart';
import 'capa_ruta_navegacion.dart';
import 'panel_simulador.dart';
import 'paneles_navegacion.dart';

/// Zoom de seguimiento (se ve la calle y las dos o tres siguientes).
const double _zoomSeguimiento = 17.5;

/// Distancia mínima a la ruta para que un toque cuente como desvío forzado.
const double _distanciaDesvioForzadoM = 60;

/// Navegación a pantalla completa para el chofer: la ruta a la próxima
/// parada, instrucciones giro a giro y llegada, sin salir de la app.
class NavegacionScreen extends ConsumerStatefulWidget {
  const NavegacionScreen({super.key});

  @override
  ConsumerState<NavegacionScreen> createState() => _NavegacionScreenState();
}

class _NavegacionScreenState extends ConsumerState<NavegacionScreen> {
  final MapController _mapa = MapController();
  bool _siguiendo = true;
  bool _mapaListo = false;
  bool _simuladorAbierto = false;
  ToqueMapa _toque = ToqueMapa.ninguno;
  String? _aviso;

  late final SimuladorUbicacionNotifier _simulador;

  @override
  void initState() {
    super.initState();
    _simulador = ref.read(simuladorUbicacionProvider.notifier);
  }

  @override
  void dispose() {
    // El recorrido simulado solo existe mientras esta pantalla está abierta.
    Future<void>.microtask(_simulador.detener);
    _mapa.dispose();
    super.dispose();
  }

  void _seguir(NavegacionState nav) {
    final pos = nav.posicion;
    if (!_siguiendo || !_mapaListo || pos == null) {
      return;
    }
    _mapa.moveAndRotate(
      LatLng(pos.latitud, pos.longitud),
      _zoomSeguimiento,
      -nav.rumbo,
    );
  }

  void _recentrar() {
    setState(() => _siguiendo = true);
    _seguir(ref.read(navegacionProvider));
  }

  void _verRutaCompleta(RutaActiva ruta) {
    final pos = ref.read(navegacionProvider).posicion;
    final puntos = <LatLng>[
      for (final GeoPunto p in _planificada(ruta))
        LatLng(p.latitud, p.longitud),
      for (final Parada p in ruta.paradas)
        LatLng(p.ubicacion.latitud, p.ubicacion.longitud),
      if (pos != null) LatLng(pos.latitud, pos.longitud),
    ];
    if (puntos.length < 2) {
      return;
    }
    setState(() => _siguiendo = false);
    _mapa
      ..rotate(0)
      ..fitCamera(
        CameraFit.coordinates(
          coordinates: puntos,
          padding: const EdgeInsets.fromLTRB(32, 180, 72, 160),
        ),
      );
  }

  List<GeoPunto> _planificada(RutaActiva ruta) {
    final codificada = ruta.encodedPolyline;
    if (codificada == null || codificada.isEmpty) {
      return const <GeoPunto>[];
    }
    try {
      return decodePolyline(codificada);
    } on FormatException {
      return const <GeoPunto>[];
    }
  }

  Future<void> _abrirGoogleMaps(RutaActiva ruta) async {
    final pendientes = <GeoPunto>[
      for (final Parada p in ruta.paradas)
        if (!p.recolectada) p.ubicacion,
    ];
    if (pendientes.isEmpty) {
      return;
    }
    final uri = googleMapsUriParadas(
      pendientes,
      origen: ref.read(navegacionProvider).posicion,
    );
    await ref.read(abrirEnlaceExternoProvider)(uri);
  }

  void _alTocarMapa(GeoPunto punto) {
    if (_toque == ToqueMapa.ninguno) {
      return;
    }
    final sim = ref.read(simuladorUbicacionProvider.notifier);
    if (_toque == ToqueMapa.forzarDesvio) {
      final tramo = ref.read(navegacionProvider).tramo;
      if (tramo != null &&
          proyectar(tramo.geometria, tramo.acum, punto).distanciaM <
              _distanciaDesvioForzadoM) {
        setState(
          () => _aviso = 'Ese punto está sobre la ruta: toca más lejos.',
        );
        return;
      }
    }
    unawaited(sim.colocar(punto));
    setState(() {
      _toque = ToqueMapa.ninguno;
      _aviso = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final nav = ref.watch(navegacionProvider);
    final ruta = ref.watch(rutaActivaProvider).value?.ruta;
    ref.listen<NavegacionState>(navegacionProvider, (
      NavegacionState? antes,
      NavegacionState ahora,
    ) {
      if (antes?.posicion != ahora.posicion ||
          antes?.rumbo != ahora.rumbo ||
          antes?.paradaId != ahora.paradaId) {
        _seguir(ahora);
      }
    });
    if (AppConfig.demoMode) {
      // Mantiene vivo el simulador mientras la pantalla está abierta.
      ref.watch(simuladorUbicacionProvider);
    }

    if (ruta == null || ruta.estado != EstadoRuta.enCurso) {
      return Scaffold(
        appBar: AppBar(title: const Text('Navegación')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Inicia la ruta para usar la navegación.',
              style: TextStyle(fontSize: 20),
            ),
          ),
        ),
      );
    }

    final siguiente = ruta.siguienteParada;
    final pendientes = <Parada>[
      for (final Parada p in ruta.paradas)
        if (!p.recolectada) p,
    ];
    final tramo = nav.tramo;
    final activa = tramo == null
        ? const <GeoPunto>[]
        : <GeoPunto>[
            if (nav.posicion != null) nav.posicion!,
            ...desdeProgreso(tramo.geometria, tramo.acum, nav.progresoM),
          ];
    final aPie = tramo != null && tramo.tieneAccesoAPie && siguiente != null
        ? <GeoPunto>[tramo.destinoCalle!, siguiente.ubicacion]
        : const <GeoPunto>[];
    final reloj = ref.watch(relojNavegacionProvider)();
    var segundosTotales = tramo?.restanteS(nav.progresoM) ?? 0;
    for (var i = 0; i < pendientes.length; i++) {
      segundosTotales += minutosPorParada * 60;
      if (i > 0) {
        segundosTotales += (pendientes[i].duracionTramoMin ?? 0) * 60;
      }
    }

    return Scaffold(
      body: Stack(
        children: <Widget>[
          FlutterMap(
            mapController: _mapa,
            options: MapOptions(
              initialCenter: nav.posicion == null
                  ? LatLng(
                      siguiente?.ubicacion.latitud ?? -38.7359,
                      siguiente?.ubicacion.longitud ?? -72.5904,
                    )
                  : LatLng(nav.posicion!.latitud, nav.posicion!.longitud),
              initialZoom: _zoomSeguimiento,
              minZoom: 5,
              maxZoom: 19,
              backgroundColor: scheme.surfaceContainerHighest,
              onMapReady: () {
                _mapaListo = true;
                _seguir(ref.read(navegacionProvider));
              },
              onTap: (TapPosition _, LatLng p) =>
                  _alTocarMapa(GeoPunto(p.latitude, p.longitude)),
              onPositionChanged: (MapCamera _, bool gesto) {
                if (gesto && _siguiendo) {
                  setState(() => _siguiendo = false);
                }
              },
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.drag |
                    InteractiveFlag.pinchZoom |
                    InteractiveFlag.doubleTapZoom,
              ),
            ),
            children: <Widget>[
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'cl.terranova.ecoruta',
                tileProvider: ref.watch(mapTileProviderProvider),
                tileBuilder: esOscuro ? tileBuilderModoOscuro : null,
              ),
              CapaRutaNavegacion(
                planificada: _planificada(ruta),
                activa: activa,
                accesoAPie: aPie,
                colorActivo: eco.info,
                colorTenue: scheme.onSurfaceVariant,
                colorBorde: scheme.surface,
                animar: !MediaQuery.disableAnimationsOf(context),
              ),
              MarkerLayer(
                markers: <Marker>[
                  for (final Parada p in ruta.paradas)
                    _marcadorParada(context, p, p.id == siguiente?.id),
                  if (tramo != null && tramo.tieneAccesoAPie)
                    Marker(
                      point: LatLng(
                        tramo.destinoCalle!.latitud,
                        tramo.destinoCalle!.longitud,
                      ),
                      width: 150,
                      height: 44,
                      child: const _EtiquetaAcceso(),
                    ),
                  if (nav.posicion case final GeoPunto pos?)
                    Marker(
                      point: LatLng(pos.latitud, pos.longitud),
                      width: 52,
                      height: 52,
                      child: _MarcadorCamion(
                        rumbo: nav.rumbo,
                        rotado: _siguiendo,
                      ),
                    ),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Material(
                        color: scheme.surface,
                        shape: const CircleBorder(),
                        elevation: 6,
                        child: IconButton(
                          tooltip: 'Salir de la navegación',
                          iconSize: 28,
                          constraints: const BoxConstraints.tightFor(
                            width: 52,
                            height: 52,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PanelInstruccion(
                          nav: nav,
                          onReintentar: () => unawaited(
                            ref.read(navegacionProvider.notifier).reintentar(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Column(
                      children: <Widget>[
                        _BotonRedondo(
                          icono: Icons.zoom_out_map_rounded,
                          tooltip: 'Ver ruta completa',
                          onTap: () => _verRutaCompleta(ruta),
                        ),
                        if (!_siguiendo) ...<Widget>[
                          const SizedBox(height: 10),
                          _BotonRedondo(
                            icono: Icons.my_location_rounded,
                            tooltip: 'Recentrar',
                            destacado: true,
                            onTap: _recentrar,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (_aviso != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(
                            _aviso!,
                            style: TextStyle(
                              color: scheme.onErrorContainer,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (AppConfig.demoMode) ...<Widget>[
                    if (_simuladorAbierto)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PanelSimulador(
                          toque: _toque,
                          hayTramo: tramo != null,
                          onToque: (ToqueMapa t) => setState(() {
                            _toque = t;
                            _aviso = null;
                          }),
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ActionChip(
                          avatar: const Icon(Icons.science_outlined, size: 20),
                          label: Text(
                            _simuladorAbierto
                                ? 'Ocultar simulador'
                                : 'Simular ubicación',
                          ),
                          onPressed: () => setState(
                            () => _simuladorAbierto = !_simuladorAbierto,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (nav.mostrarAlternativas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PanelAlternativas(
                        alternativas: nav.alternativas,
                        elegida: nav.tramo,
                        onElegir: (int i) => ref
                            .read(navegacionProvider.notifier)
                            .elegirAlternativa(i),
                      ),
                    ),
                  if (nav.llegando &&
                      !nav.llegadaPospuesta &&
                      siguiente != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TarjetaLlegada(
                        parada: siguiente,
                        hayMasParadas: pendientes.length > 1,
                        onRecolectada: () => unawaited(
                          ref
                              .read(navegacionProvider.notifier)
                              .marcarRecolectadaYSeguir(),
                        ),
                        onAunNo: () => ref
                            .read(navegacionProvider.notifier)
                            .posponerLlegada(),
                      ),
                    ),
                  BarraInferior(
                    nav: nav,
                    pendientes: pendientes,
                    segundosTotales: segundosTotales,
                    ahora: reloj,
                    menu: _menuAcciones(ruta),
                    accion: nav.llegando && nav.llegadaPospuesta
                        ? FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: () => unawaited(
                              ref
                                  .read(navegacionProvider.notifier)
                                  .marcarRecolectadaYSeguir(),
                            ),
                            child: const Text('Marcar recolectado'),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuAcciones(RutaActiva ruta) {
    return PopupMenuButton<String>(
      tooltip: 'Más opciones',
      icon: const Icon(Icons.more_horiz_rounded),
      iconSize: 28,
      constraints: const BoxConstraints(minWidth: 48),
      onSelected: (String v) {
        if (v == 'maps') {
          unawaited(_abrirGoogleMaps(ruta));
        } else {
          Navigator.of(context).pop();
        }
      },
      itemBuilder: (BuildContext _) => const <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'maps',
          child: Row(
            children: <Widget>[
              Icon(Icons.map_outlined),
              SizedBox(width: 12),
              Text('Abrir en Google Maps'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'terminar',
          child: Row(
            children: <Widget>[
              Icon(Icons.stop_circle_outlined),
              SizedBox(width: 12),
              Text('Terminar navegación'),
            ],
          ),
        ),
      ],
    );
  }

  Marker _marcadorParada(BuildContext context, Parada p, bool destacada) {
    final scheme = Theme.of(context).colorScheme;
    final lado = destacada ? 44.0 : 32.0;
    return Marker(
      point: LatLng(p.ubicacion.latitud, p.ubicacion.longitud),
      width: lado,
      height: lado,
      child: Semantics(
        label: 'Parada ${p.orden}: ${p.nombre}',
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.recolectada
                ? scheme.surfaceContainerHighest
                : (destacada ? scheme.error : scheme.secondary),
            border: Border.all(color: scheme.surface, width: 3),
          ),
          child: Center(
            child: p.recolectada
                ? Icon(Icons.check_rounded, size: 18, color: scheme.onSurface)
                : Text(
                    '${p.orden}',
                    style: TextStyle(
                      color: destacada ? scheme.onError : scheme.onSecondary,
                      fontWeight: FontWeight.w900,
                      fontSize: destacada ? 20 : 15,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _MarcadorCamion extends StatelessWidget {
  const _MarcadorCamion({required this.rumbo, required this.rotado});

  final double rumbo;

  /// En seguimiento el mapa ya gira con el rumbo: la flecha apunta hacia arriba.
  final bool rotado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Tu camión',
      child: Transform.rotate(
        angle: rotado ? 0 : rumbo * 3.141592653589793 / 180,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary,
            border: Border.all(color: scheme.onPrimary, width: 4),
            boxShadow: const <BoxShadow>[
              BoxShadow(blurRadius: 8, color: Color(0x66000000)),
            ],
          ),
          child: Icon(
            Icons.navigation_rounded,
            color: scheme.onPrimary,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _EtiquetaAcceso extends StatelessWidget {
  const _EtiquetaAcceso();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.tertiary, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.directions_walk_rounded,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Acceso a pie / ingreso',
              maxLines: 2,
              style: TextStyle(
                color: scheme.onTertiaryContainer,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({
    required this.icono,
    required this.tooltip,
    required this.onTap,
    this.destacado = false,
  });

  final IconData icono;
  final String tooltip;
  final VoidCallback onTap;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: destacado ? scheme.primary : scheme.surface,
      shape: const CircleBorder(),
      elevation: 6,
      child: IconButton(
        tooltip: tooltip,
        iconSize: 26,
        constraints: const BoxConstraints.tightFor(width: 52, height: 52),
        color: destacado ? scheme.onPrimary : scheme.onSurface,
        icon: Icon(icono),
        onPressed: onTap,
      ),
    );
  }
}
