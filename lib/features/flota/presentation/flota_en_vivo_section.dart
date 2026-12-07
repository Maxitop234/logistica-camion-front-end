import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/format/zona_horaria.dart';
import '../../../core/theme/colores_chofer.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../importaciones/data/importaciones_repository.dart';
import '../../importaciones/presentation/importar_dialog.dart';
import '../../importaciones/presentation/sin_ubicacion_card.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../puntos/domain/sector.dart';
import '../../puntos/presentation/barra_seleccion.dart';
import '../../puntos/presentation/punto_detalle_dialog.dart';
import '../../puntos/presentation/punto_form_dialog.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../../rutas/presentation/mapa_extremos.dart';
import '../application/filtro_en_ruta_notifier.dart';
import '../application/filtro_nivel_mapa_notifier.dart';
import '../application/filtro_sector_mapa_notifier.dart';
import '../application/filtro_tipo_mapa_notifier.dart';
import '../application/fleet_map_polling_notifier.dart';
import '../application/lista_mapa_notifier.dart';
import '../application/seleccion_puntos_notifier.dart';
import '../domain/flota_en_vivo.dart';
import 'camion_flota_detalle_dialog.dart';
import 'contador_puntos.dart';
import 'filtro_en_ruta_chips.dart';
import 'filtro_nivel_chips.dart';

const GeoPunto _centroTemuco = GeoPunto(-38.7359, -72.5904);

/// Sección "Mapa" del administrador: flota GPS real (`GET /api/v1/gps/flota`)
/// y puntos de reciclaje reales (`GET /api/v1/puntos`).
class FlotaEnVivoSection extends ConsumerStatefulWidget {
  const FlotaEnVivoSection({super.key});

  @override
  ConsumerState<FlotaEnVivoSection> createState() => _FlotaEnVivoSectionState();
}

class _FlotaEnVivoSectionState extends ConsumerState<FlotaEnVivoSection> {
  bool _modoNuevoPunto = false;
  GeoPunto? _previewNuevoPunto;
  TrazaRuta? _trazaActiva;

  /// Punto importado que se está ubicando con un toque en el mapa.
  PuntoSinUbicacion? _porUbicar;

  Future<void> _abrirCrearEn(GeoPunto posicion) async {
    setState(() => _previewNuevoPunto = posicion);
    await showPuntoFormDialog(context, posicionInicial: posicion);
    if (!mounted) {
      return;
    }
    setState(() {
      _modoNuevoPunto = false;
      _previewNuevoPunto = null;
    });
  }

  Future<void> _ubicar(GeoPunto posicion) async {
    final pendiente = _porUbicar!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _porUbicar = null);
    try {
      await ref
          .read(apiClientProvider)
          .send(
            'POST',
            '/puntos-por-ubicar/${pendiente.id}/ubicar',
            body: <String, Object?>{
              'latitud': posicion.latitud,
              'longitud': posicion.longitud,
            },
          );
      if (mounted) {
        ref.invalidate(puntosSinUbicacionProvider);
        _actualizarTodo();
        showEcoSnackBar(messenger, '«${pendiente.nombre}» quedó en el mapa.');
      }
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message);
    }
  }

  void _alternarModoSeleccion() {
    final notifier = ref.read(seleccionPuntosProvider.notifier);
    if (ref.read(seleccionPuntosProvider).activa) {
      notifier.salir();
      return;
    }
    setState(() {
      _modoNuevoPunto = false;
      _previewNuevoPunto = null;
      _porUbicar = null;
    });
    notifier.activar();
  }

  void _alternarModoNuevoPunto() {
    ref.read(seleccionPuntosProvider.notifier).salir();
    setState(() {
      _modoNuevoPunto = !_modoNuevoPunto;
      if (!_modoNuevoPunto) {
        _previewNuevoPunto = null;
      }
    });
  }

  Future<void> _abrirDetalleCamion(CamionEnMapa camion) async {
    await showCamionFlotaDetalleDialog(
      context,
      camion: camion,
      onVerTrazaEnMapa: (TrazaRuta traza) {
        if (mounted) {
          setState(() => _trazaActiva = traza);
        }
      },
    );
  }

  void _actualizarTodo() {
    ref.read(fleetMapPollingProvider.notifier).actualizar();
    ref.invalidate(puntosAdminProvider);
  }

  @override
  Widget build(BuildContext context) {
    final flotaAsync = ref.watch(fleetMapPollingProvider);
    final flota = flotaAsync.value;
    final camiones = flota?.camiones ?? const <CamionEnMapa>[];
    final camionesEnRuta = flota?.camionesEnRuta ?? 0;

    final seleccion = ref.watch(seleccionPuntosProvider);
    final puntosAsync = ref.watch(puntosAdminProvider);
    final todosLosPuntos = puntosAsync.value ?? const <PuntoReciclaje>[];

    // Sin sectores (API antigua o error) se muestran todos los puntos.
    final sectores = ref.watch(sectoresProvider).value ?? const <Sector>[];
    final diaIso = hoyNegocio().weekday;
    final filtro = _filtroVigente(
      ref.watch(filtroSectorMapaProvider),
      sectores,
    );
    final puntosDelSector = filtrarPuntosPorSector(
      todosLosPuntos,
      filtro,
      sectores: sectores,
      diaIso: diaIso,
    );
    final filtroNivel = ref.watch(filtroNivelMapaProvider);
    final filtroEnRuta = ref.watch(filtroEnRutaProvider);
    final filtroTipo = ref.watch(filtroTipoMapaProvider);
    final puntosDelTipo = puntosDelSector.where(filtroTipo.incluye).toList();
    final enRuta = choferesEnRuta(todosLosPuntos);
    final puntos = puntosDelTipo
        .where(filtroNivel.incluye)
        .where(filtroEnRuta.incluye)
        .toList();
    // Los desactivados solo cuentan en el total cuando se pide verlos.
    final totalPuntos = puntosDelTipo
        .where((PuntoReciclaje p) => p.activo || filtroNivel.desactivados)
        .length;
    final puntosActivos = puntosDelSector
        .where((PuntoReciclaje p) => p.activo)
        .toList();
    final puntosListos = puntosActivos
        .where((PuntoReciclaje p) => p.listoParaRecolectar)
        .length;
    // ADR-0013: sin medición vigente entran a la ruta si su sector recolecta hoy.
    final diasPorSector = <int, List<int>>{
      for (final Sector s in sectores)
        if (s.activo) s.id: s.diasRecoleccion,
    };
    final puntosPorCalendario = puntosActivos
        .where(
          (PuntoReciclaje p) =>
              (p.sinMedicion || !p.estadoVigente) &&
              (diasPorSector[p.sectorId]?.contains(diaIso) ?? false),
        )
        .length;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        EcoCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _GrillaPareja(
                anchoMinimo: 240,
                children: <Widget>[
                  EcoInfoChip(
                    icon: Icons.local_shipping_outlined,
                    label: 'En ruta: $camionesEnRuta / ${camiones.length}',
                  ),
                  EcoInfoChip(
                    icon: Icons.delete_outline_rounded,
                    label:
                        'Listos para recolectar: $puntosListos / '
                        '${puntosActivos.length}',
                  ),
                  EcoInfoChip(
                    icon: Icons.event_available_outlined,
                    label:
                        'Sin medición, toca hoy por calendario: '
                        '$puntosPorCalendario',
                  ),
                  if (flota != null)
                    Tooltip(
                      message:
                          'Se actualiza cada ${intervaloPollingFlota.inSeconds} segundos',
                      child: EcoInfoChip(
                        icon: Icons.timer_outlined,
                        label: 'Actualizado ${horaLarga(flota.actualizadoEn)}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _GrillaPareja(
                anchoMinimo: 170,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _actualizarTodo,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Actualizar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (await showImportarDialog(
                        context,
                        tipo: TipoImportacion.puntos,
                      )) {
                        ref.invalidate(sectoresProvider);
                        ref.invalidate(puntosSinUbicacionProvider);
                        _actualizarTodo();
                      }
                    },
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text('Importar puntos'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _alternarModoSeleccion,
                    icon: Icon(
                      seleccion.activa
                          ? Icons.close_rounded
                          : Icons.checklist_rounded,
                    ),
                    label: Text(
                      seleccion.activa ? 'Terminar selección' : 'Seleccionar',
                    ),
                  ),
                  if (_modoNuevoPunto)
                    OutlinedButton.icon(
                      onPressed: _alternarModoNuevoPunto,
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Cancelar'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _alternarModoNuevoPunto,
                      icon: const Icon(Icons.add_location_alt_rounded),
                      label: const Text('Nuevo punto'),
                    ),
                ],
              ),
              const Divider(height: 28),
              _FiltrosMapa(
                selectorSector: sectores.isEmpty
                    ? null
                    : _SelectorSector(
                        filtro: filtro,
                        sectores: sectores,
                        puntos: <PuntoReciclaje>[
                          for (final PuntoReciclaje p in todosLosPuntos)
                            if (p.activo) p,
                        ],
                        diaIso: diaIso,
                      ),
              ),
              FiltroEnRutaChips(choferes: enRuta),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EcoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (_modoNuevoPunto) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: eco.infoContenedor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.touch_app_rounded,
                        color: eco.onInfoContenedor,
                      ),
                      Text(
                        'Toca cualquier lugar del mapa para ubicar el nuevo '
                        'punto de reciclaje.',
                        style: TextStyle(
                          color: eco.onInfoContenedor,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _abrirCrearEn(_centroTemuco),
                        icon: const Icon(Icons.my_location_rounded),
                        label: const Text('Elegir centro'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_porUbicar case final PuntoSinUbicacion p?) ...<Widget>[
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Toca el mapa para ubicar «${p.nombre}».',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => _porUbicar = null),
                      child: const Text('Cancelar'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (_trazaActiva case final TrazaRuta traza?) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: eco.infoContenedor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Icon(Icons.timeline_rounded, color: eco.onInfoContenedor),
                      Text(
                        'Traza real de ${traza.patente} (${traza.choferNombre}) · '
                        '${traza.distanciaRealKm.toStringAsFixed(1)} km reales '
                        '(${traza.puntosReales.length} pings)',
                        style: TextStyle(
                          color: eco.onInfoContenedor,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _trazaActiva = null),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Ocultar traza'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if ((flotaAsync.isLoading && flota == null) ||
                  (puntosAsync.isLoading &&
                      todosLosPuntos.isEmpty)) ...<Widget>[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
              if (flotaAsync.hasError && flota == null) ...<Widget>[
                ErrorRetry(
                  message: flotaAsync.error is ApiException
                      ? (flotaAsync.error! as ApiException).message
                      : 'No se pudo cargar la posición en vivo de la flota.',
                  onRetry: _actualizarTodo,
                ),
                const SizedBox(height: 12),
              ],
              if (todosLosPuntos.isNotEmpty && puntos.isEmpty) ...<Widget>[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: eco.infoContenedor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _mensajeSinPuntos(
                      filtro: filtro,
                      diaIso: diaIso,
                      tipo: filtroTipo,
                      nivel: filtroNivel,
                      puntosDelSector: puntosDelSector,
                    ),
                    style: TextStyle(
                      color: eco.onInfoContenedor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (puntosAsync.hasError && todosLosPuntos.isEmpty) ...<Widget>[
                ErrorRetry(
                  message: puntosAsync.error is ApiException
                      ? (puntosAsync.error! as ApiException).message
                      : 'No se pudieron cargar los puntos de reciclaje.',
                  onRetry: () => ref.invalidate(puntosAdminProvider),
                ),
                const SizedBox(height: 12),
              ],
              if (seleccion.activa) ...<Widget>[
                BarraSeleccion(
                  todos: todosLosPuntos,
                  visibles: puntos,
                  sectores: sectores,
                ),
                const SizedBox(height: 12),
              ],
              if (puntosAsync.hasValue) ...<Widget>[
                ContadorPuntos(visibles: puntos, total: totalPuntos),
                const SizedBox(height: 12),
              ],
              EcoMap(
                // La pantalla completa no se actualiza al marcar puntos.
                permitirPantallaCompleta: !seleccion.activa,
                semanticLabel:
                    'Mapa de Temuco con ${camiones.length} camiones y '
                    '${puntos.length} puntos de reciclaje',
                claveEncuadre: '${filtro.clave}|${filtroEnRuta.clave}',
                trazado: _trazaActiva?.puntosPlanificados ?? const <GeoPunto>[],
                trazadoReal: _trazaActiva?.puntosReales ?? const <GeoPunto>[],
                onMapTap: _porUbicar != null
                    ? _ubicar
                    : (_modoNuevoPunto ? _abrirCrearEn : null),
                marcadorFijo: marcadorPlanta(context),
                marcadores: <MapaMarcador>[
                  for (final PuntoReciclaje p in puntos)
                    _marcadorPunto(context, p, enRuta, seleccion),
                  if (_previewNuevoPunto != null)
                    MapaMarcador(
                      posicion: _previewNuevoPunto!,
                      descripcion: 'Ubicación seleccionada para nuevo punto',
                      fondo: scheme.primary,
                      texto: scheme.onPrimary,
                      borde: scheme.surface,
                      icono: Icons.add_location_alt_rounded,
                      destacado: true,
                    ),
                  for (final CamionEnMapa c in camiones)
                    if (c.posicion case final GeoPunto pos?)
                      MapaMarcador(
                        posicion: pos,
                        descripcion:
                            'Camión ${c.patente} · ${c.chofer} · '
                            '${c.velocidadKmh.toStringAsFixed(0)} km/h · '
                            '${c.estadoSenal.etiqueta}',
                        fondo: c.enRuta ? scheme.primary : scheme.outline,
                        texto: c.enRuta ? scheme.onPrimary : scheme.surface,
                        borde: scheme.surface,
                        icono: Icons.local_shipping_rounded,
                        destacado: true,
                        onTap: seleccion.activa
                            ? null
                            : () => _abrirDetalleCamion(c),
                      ),
                ],
              ),
              const SizedBox(height: 12),
              FiltroNivelChips(
                extras: <Widget>[
                  _LeyendaChip(
                    fondo: scheme.primary,
                    textoColor: scheme.onPrimary,
                    icono: Icons.local_shipping_rounded,
                    texto: 'Camión en ruta',
                  ),
                  if (_trazaActiva != null)
                    _LeyendaChip(
                      fondo: eco.infoContenedor,
                      textoColor: eco.onInfoContenedor,
                      icono: Icons.timeline_rounded,
                      texto: 'Traza real GPS',
                    ),
                ],
              ),
            ],
          ),
        ),
        SinUbicacionCard(
          onUbicar: (PuntoSinUbicacion p) => setState(() {
            _porUbicar = p;
            _modoNuevoPunto = false;
            _previewNuevoPunto = null;
          }),
        ),
        const SizedBox(height: 16),
        _SelectorLista(camiones: camiones.length, contenedores: puntos.length),
        const SizedBox(height: 12),
        switch (ref.watch(listaMapaProvider)) {
          ListaMapa.camiones => _ListaCamiones(
            camiones: camiones,
            onTapCamion: _abrirDetalleCamion,
          ),
          ListaMapa.contenedores => _ListaPuntos(
            puntos: puntos,
            seleccion: seleccion,
            onAlternar: (PuntoReciclaje p) =>
                ref.read(seleccionPuntosProvider.notifier).alternar(p.id),
            onTapPunto: (PuntoReciclaje p) =>
                showPuntoDetalleDialog(context, punto: p, esAdmin: true),
          ),
        },
      ],
    );
  }

  /// Filtro aplicable: todos si no hay sectores; hoy si el sector guardado
  /// ya no existe.
  FiltroSectorMapa _filtroVigente(
    FiltroSectorMapa guardado,
    List<Sector> sectores,
  ) {
    if (sectores.isEmpty) {
      return const FiltroTodos();
    }
    if (guardado case FiltroUnSector(:final int sectorId)
        when !sectores.any((Sector s) => s.id == sectorId)) {
      return const FiltroHoy();
    }
    return guardado;
  }

  /// Explica por qué el mapa quedó sin puntos con los filtros elegidos.
  String _mensajeSinPuntos({
    required FiltroSectorMapa filtro,
    required int diaIso,
    required FiltroTipoMapa tipo,
    required FiltroNivelMapa nivel,
    required List<PuntoReciclaje> puntosDelSector,
  }) {
    final sinCondominios =
        tipo == FiltroTipoMapa.condominios &&
        puntosDelSector.isNotEmpty &&
        !puntosDelSector.where(tipo.incluye).any(nivel.incluye);
    if (sinCondominios) {
      final conNivel = nivel.esTodos ? '' : ' con este nivel';
      final enSector = filtro is FiltroTodos ? '' : ' en el sector elegido';
      return 'No hay condominios$conNivel$enSector.';
    }
    return filtro is FiltroHoy
        ? 'Hoy (${nombreDiaIso(diaIso)}) no hay sectores con recolección '
              'programada. Elige un sector o «Todos los sectores».'
        : 'Este filtro no tiene puntos de reciclaje.';
  }

  MapaMarcador _marcadorPunto(
    BuildContext context,
    PuntoReciclaje p,
    List<AsignacionEnRuta> enRuta,
    SeleccionPuntos seleccion,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final seleccionado = seleccion.ids.contains(p.id);
    final marca = seleccionado ? ' · seleccionado' : '';
    void alTocar() => seleccion.activa
        ? ref.read(seleccionPuntosProvider.notifier).alternar(p.id)
        : showPuntoDetalleDialog(context, punto: p, esAdmin: true);
    if (p.enRuta case final AsignacionEnRuta a?) {
      // Color del chofer más su número como insignia (no depende del color).
      final indice = enRuta.indexWhere(
        (AsignacionEnRuta x) => x.choferId == a.choferId,
      );
      return MapaMarcador(
        posicion: p.posicion,
        descripcion:
            '${p.nombre}: en ruta #${a.rutaId} de ${a.chofer} '
            '(${indice + 1})$marca',
        fondo: colorDeChofer(indice),
        texto: Colors.white,
        borde: scheme.surface,
        etiqueta: '${indice + 1}',
        destacado: true,
        seleccionado: seleccionado,
        onTap: alTocar,
      );
    }
    if (!p.activo) {
      return MapaMarcador(
        posicion: p.posicion,
        descripcion: '${p.nombre} (inactivo)$marca',
        fondo: scheme.surfaceContainerHighest,
        texto: scheme.onSurfaceVariant,
        borde: scheme.outline,
        icono: Icons.delete_outline_rounded,
        seleccionado: seleccionado,
        onTap: alTocar,
      );
    }
    final colores = p.sinMedicion
        ? (
            fondo: scheme.surface,
            texto: scheme.onSurface,
            borde: scheme.outline,
          )
        : coloresLlenado(context, p.estadoLlenado);
    final nivel = p.sinMedicion
        ? 'sin medición'
        : '${p.estadoLlenado.etiqueta} ${p.porcentajeLlenado} %';
    return MapaMarcador(
      posicion: p.posicion,
      descripcion: '${p.nombre}: $nivel${p.tieneSensor ? ' · IoT' : ''}$marca',
      fondo: colores.fondo,
      texto: colores.texto,
      borde: colores.borde,
      icono: p.tipoPunto == TipoPunto.condominio
          ? Icons.apartment_rounded
          : Icons.delete_outline_rounded,
      seleccionado: seleccionado,
      onTap: alTocar,
    );
  }
}

class _LeyendaChip extends StatelessWidget {
  const _LeyendaChip({
    required this.fondo,
    required this.textoColor,
    required this.icono,
    required this.texto,
  });

  final Color fondo;
  final Color textoColor;
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 18, color: textoColor),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              color: textoColor,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// Grilla de columnas del mismo ancho para los indicadores y las acciones.
///
/// Usa la mayor cantidad de columnas que cabe con [anchoMinimo] por celda y
/// que reparte los elementos en filas completas (4 → 2 → 1, 3 → 1), para que
/// ninguno quede solo y disparejo en la última fila.
class _GrillaPareja extends StatelessWidget {
  const _GrillaPareja({required this.anchoMinimo, required this.children});

  final double anchoMinimo;
  final List<Widget> children;

  static const double _espacio = 8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final n = children.length;
        final caben =
            ((constraints.maxWidth + _espacio) / (anchoMinimo + _espacio))
                .floor()
                .clamp(1, n);
        var columnas = caben;
        while (columnas > 1 && n % columnas != 0) {
          columnas--;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < n; i += columnas) ...<Widget>[
              if (i > 0) const SizedBox(height: _espacio),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var j = i; j < i + columnas && j < n; j++) ...<Widget>[
                      if (j > i) const SizedBox(width: _espacio),
                      Expanded(child: children[j]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Filtros del mapa: sector y tipo lado a lado en pantallas anchas, uno bajo
/// el otro en celular.
class _FiltrosMapa extends StatelessWidget {
  const _FiltrosMapa({required this.selectorSector});

  final Widget? selectorSector;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final sector = selectorSector;
        if (!isWideLayout(context, constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (sector != null) ...<Widget>[
                sector,
                const SizedBox(height: 12),
              ],
              const _SelectorTipo(),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (sector != null) ...<Widget>[
              Expanded(flex: 3, child: sector),
              const SizedBox(width: 12),
            ],
            const Expanded(flex: 2, child: _SelectorTipo()),
          ],
        );
      },
    );
  }
}

/// Selector de los puntos que dibuja el mapa: sectores de hoy, uno o todos.
class _SelectorSector extends ConsumerWidget {
  const _SelectorSector({
    required this.filtro,
    required this.sectores,
    required this.puntos,
    required this.diaIso,
  });

  final FiltroSectorMapa filtro;
  final List<Sector> sectores;
  final List<PuntoReciclaje> puntos;
  final int diaIso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final porSector = <int?, int>{};
    for (final PuntoReciclaje p in puntos) {
      porSector[p.sectorId] = (porSector[p.sectorId] ?? 0) + 1;
    }
    final deHoy = sectoresDelDia(sectores, diaIso);
    final puntosHoy = deHoy.fold<int>(
      0,
      (int total, Sector s) => total + (porSector[s.id] ?? 0),
    );
    final sinSector = porSector[null] ?? 0;

    String conPuntos(String texto, int n) =>
        '$texto · $n ${n == 1 ? 'punto' : 'puntos'}';

    final opciones = <(FiltroSectorMapa, String)>[
      (
        const FiltroHoy(),
        conPuntos(
          'Recolección de hoy (${nombreDiaIso(diaIso)}, '
          '${deHoy.length} ${deHoy.length == 1 ? 'sector' : 'sectores'})',
          puntosHoy,
        ),
      ),
      for (final Sector s in sectores)
        (FiltroUnSector(s.id), conPuntos(s.etiqueta, porSector[s.id] ?? 0)),
      if (sinSector > 0)
        (const FiltroSinSector(), conPuntos('Sin sector', sinSector)),
      (const FiltroTodos(), conPuntos('Todos los sectores', puntos.length)),
    ];

    return DropdownButtonFormField<String>(
      initialValue: filtro.clave,
      isExpanded: true,
      // Altura libre: los nombres largos de sector pasan a dos líneas en
      // celular en vez de cortarse.
      itemHeight: null,
      decoration: const InputDecoration(
        labelText: 'Puntos en el mapa',
        prefixIcon: Icon(Icons.layers_outlined),
      ),
      selectedItemBuilder: (BuildContext context) => <Widget>[
        for (final (FiltroSectorMapa _, String etiqueta) in opciones)
          Align(alignment: Alignment.centerLeft, child: Text(etiqueta)),
      ],
      items: <DropdownMenuItem<String>>[
        for (final (FiltroSectorMapa f, String etiqueta) in opciones)
          DropdownMenuItem<String>(
            value: f.clave,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(etiqueta),
            ),
          ),
      ],
      onChanged: (String? clave) {
        if (clave != null) {
          ref
              .read(filtroSectorMapaProvider.notifier)
              .elegir(FiltroSectorMapa.desdeClave(clave));
        }
      },
    );
  }
}

/// Selector del tipo de punto que se ve en el mapa y en la lista.
class _SelectorTipo extends ConsumerWidget {
  const _SelectorTipo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DropdownButtonFormField<FiltroTipoMapa>(
      initialValue: ref.watch(filtroTipoMapaProvider),
      isExpanded: true,
      itemHeight: null,
      decoration: const InputDecoration(
        labelText: 'Tipo de punto',
        prefixIcon: Icon(Icons.apartment_rounded),
      ),
      selectedItemBuilder: (BuildContext context) => <Widget>[
        for (final FiltroTipoMapa f in FiltroTipoMapa.values)
          Align(alignment: Alignment.centerLeft, child: Text(f.etiqueta)),
      ],
      items: <DropdownMenuItem<FiltroTipoMapa>>[
        for (final FiltroTipoMapa f in FiltroTipoMapa.values)
          DropdownMenuItem<FiltroTipoMapa>(
            value: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(f.etiqueta),
            ),
          ),
      ],
      onChanged: (FiltroTipoMapa? f) {
        if (f != null) {
          ref.read(filtroTipoMapaProvider.notifier).elegir(f);
        }
      },
    );
  }
}

/// Interruptor para elegir qué se lista bajo el mapa (el mapa no cambia).
class _SelectorLista extends ConsumerWidget {
  const _SelectorLista({required this.camiones, required this.contenedores});

  final int camiones;
  final int contenedores;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actual = ref.watch(listaMapaProvider);
    return SegmentedButton<ListaMapa>(
      showSelectedIcon: false,
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
      ),
      segments: <ButtonSegment<ListaMapa>>[
        ButtonSegment<ListaMapa>(
          value: ListaMapa.camiones,
          icon: const Icon(Icons.local_shipping_outlined),
          label: Text('${ListaMapa.camiones.etiqueta} ($camiones)'),
        ),
        ButtonSegment<ListaMapa>(
          value: ListaMapa.contenedores,
          icon: const Icon(Icons.delete_outline_rounded),
          label: Text('${ListaMapa.contenedores.etiqueta} ($contenedores)'),
        ),
      ],
      selected: <ListaMapa>{actual},
      onSelectionChanged: (Set<ListaMapa> s) =>
          ref.read(listaMapaProvider.notifier).elegir(s.first),
    );
  }
}

/// Tarjetas en una columna (celular) o en dos (pantallas anchas).
class _GrillaTarjetas extends StatelessWidget {
  const _GrillaTarjetas({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < 760) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          );
        }
        final ancho = (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          children: <Widget>[
            for (final Widget w in children) SizedBox(width: ancho, child: w),
          ],
        );
      },
    );
  }
}

class _ListaCamiones extends StatelessWidget {
  const _ListaCamiones({required this.camiones, required this.onTapCamion});

  final List<CamionEnMapa> camiones;
  final ValueChanged<CamionEnMapa> onTapCamion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (camiones.isEmpty) {
      return const EcoCard(
        padding: EdgeInsets.all(20),
        child: Text(
          'No hay camiones activos transmitiendo ubicación por el momento.',
          style: TextStyle(fontSize: 15),
        ),
      );
    }

    return _GrillaTarjetas(
      children: <Widget>[
        for (final CamionEnMapa c in camiones)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTapCamion(c),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          EcoChoferAvatar(
                            config: c.choferAvatar,
                            size: 44,
                            semanticLabel: 'Avatar de ${c.chofer}',
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${c.patente} · ${c.chofer}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  c.enRuta
                                      ? '${c.velocidadKmh.toStringAsFixed(0)} km/h · '
                                            '${c.distanciaRealKm.toStringAsFixed(1)} km reales · '
                                            '${c.descripcionAntiguedad}'
                                      : 'En planta · ${c.descripcionAntiguedad}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: scheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          EstadoSenalBadge(estado: c.estadoSenal),
                          if (c.enRuta && c.paradasTotales > 0)
                            Text(
                              'Paradas ${c.paradasAtendidas} de ${c.paradasTotales}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      if (c.enRuta && c.paradasTotales > 0) ...<Widget>[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: c.paradasAtendidas / c.paradasTotales,
                            minHeight: 8,
                            backgroundColor: scheme.surfaceContainerHighest,
                            semanticsLabel: 'Avance de la ruta de ${c.patente}',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ListaPuntos extends StatelessWidget {
  const _ListaPuntos({
    required this.puntos,
    required this.seleccion,
    required this.onAlternar,
    required this.onTapPunto,
  });

  final List<PuntoReciclaje> puntos;
  final SeleccionPuntos seleccion;
  final ValueChanged<PuntoReciclaje> onAlternar;
  final ValueChanged<PuntoReciclaje> onTapPunto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    if (puntos.isEmpty) {
      return const EcoCard(
        padding: EdgeInsets.all(20),
        child: Text(
          'No hay puntos que mostrar con estos filtros. Si aún no registras '
          'puntos, usa «Nuevo punto» para ubicar uno en el mapa.',
          style: TextStyle(fontSize: 15),
        ),
      );
    }

    final ordenados = <PuntoReciclaje>[...puntos]
      ..sort((PuntoReciclaje a, PuntoReciclaje b) {
        if (a.activo != b.activo) {
          return a.activo ? -1 : 1;
        }
        return b.porcentajeLlenado.compareTo(a.porcentajeLlenado);
      });

    return _GrillaTarjetas(
      children: <Widget>[
        for (final PuntoReciclaje p in ordenados)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Opacity(
              opacity: p.activo ? 1.0 : 0.68,
              child: Card(
                clipBehavior: Clip.antiAlias,
                shape: seleccion.ids.contains(p.id)
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: scheme.primary, width: 2),
                      )
                    : null,
                child: InkWell(
                  onTap: () => seleccion.activa ? onAlternar(p) : onTapPunto(p),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Checkbox(
                              value: seleccion.ids.contains(p.id),
                              onChanged: (_) => onAlternar(p),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                              semanticLabel: 'Seleccionar ${p.nombre}',
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              p.tipoPunto == TipoPunto.condominio
                                  ? Icons.apartment_rounded
                                  : Icons.delete_outline_rounded,
                              color: p.activo
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    p.nombre,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.tipoPunto.etiqueta} · ${p.direccion}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: p.porcentajeLlenado / 100,
                            minHeight: 8,
                            color: coloresLlenado(
                              context,
                              p.estadoLlenado,
                            ).borde,
                            backgroundColor: scheme.surfaceContainerHighest,
                            semanticsLabel: 'Llenado de ${p.nombre}',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            if (p.sinMedicion)
                              const Text(
                                'Sin medición',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            else
                              EstadoLlenadoBadge(
                                estado: p.estadoLlenado,
                                sufijo: '· ${p.porcentajeLlenado} %',
                              ),
                            if (!p.sinMedicion || p.tieneSensor)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: p.tieneSensor
                                      ? eco.infoContenedor
                                      : scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  p.tieneSensor
                                      ? 'IoT · ${p.sensorCodigo ?? 'ESP32'}'
                                      : etiquetaOrigenLectura(
                                          p.origenActualizacion,
                                        ),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: p.tieneSensor
                                        ? eco.onInfoContenedor
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            if (!p.activo)
                              const EcoStatusBadge(
                                label: 'Inactivo',
                                ok: false,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _detallePie(p),
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _detallePie(PuntoReciclaje p) {
    final partes = <String>[
      'Altura ${p.alturaContenedorCm.toStringAsFixed(0)} cm',
      if (p.bateriaVoltaje != null)
        'Batería ${p.bateriaVoltaje!.toStringAsFixed(2)} V',
      if (p.ultimaActualizacion != null)
        'Actualizado ${horaCorta(p.ultimaActualizacion!)}',
    ];
    return partes.join(' · ');
  }
}
