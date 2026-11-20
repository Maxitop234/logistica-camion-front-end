import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/widgets/error_retry.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../puntos/presentation/punto_detalle_dialog.dart';
import '../../puntos/presentation/punto_form_dialog.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/fleet_map_polling_notifier.dart';
import '../application/lista_mapa_notifier.dart';
import '../domain/flota_en_vivo.dart';

const GeoPunto _centroTemuco = GeoPunto(-38.7359, -72.5904);

/// Sección "Mapa" del administrador: camiones en vivo y puntos de reciclaje
/// reales persistidos en la API (con soporte para sensores ESP32).
class FlotaEnVivoSection extends ConsumerStatefulWidget {
  const FlotaEnVivoSection({super.key});

  @override
  ConsumerState<FlotaEnVivoSection> createState() => _FlotaEnVivoSectionState();
}

class _FlotaEnVivoSectionState extends ConsumerState<FlotaEnVivoSection> {
  bool _modoNuevoPunto = false;
  GeoPunto? _previewNuevoPunto;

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

  void _alternarModoNuevoPunto() {
    setState(() {
      _modoNuevoPunto = !_modoNuevoPunto;
      if (!_modoNuevoPunto) {
        _previewNuevoPunto = null;
      }
    });
  }

  void _actualizarTodo() {
    ref.read(fleetMapPollingProvider.notifier).actualizar();
    ref.invalidate(puntosAdminProvider);
  }

  @override
  Widget build(BuildContext context) {
    final flota = ref.watch(fleetMapPollingProvider);
    final puntosAsync = ref.watch(puntosAdminProvider);
    final puntos = puntosAsync.value ?? const <PuntoReciclaje>[];
    final puntosActivos = puntos.where((PuntoReciclaje p) => p.activo).toList();
    final puntosListos = puntosActivos
        .where((PuntoReciclaje p) => p.listoParaRecolectar)
        .length;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            EcoInfoChip(
              icon: Icons.local_shipping_outlined,
              label:
                  'En ruta: ${flota.camionesEnRuta} / ${flota.camiones.length}',
            ),
            EcoInfoChip(
              icon: Icons.delete_outline_rounded,
              label:
                  'Listos para recolectar: $puntosListos / '
                  '${puntosActivos.length}',
            ),
            EcoInfoChip(
              icon: Icons.timer_outlined,
              label:
                  'Actualizado ${horaLarga(flota.actualizadoEn)} · cada '
                  '${intervaloPollingFlota.inSeconds} s',
            ),
            OutlinedButton.icon(
              onPressed: _actualizarTodo,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualizar'),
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
              if (puntosAsync.isLoading && puntos.isEmpty) ...<Widget>[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
              if (puntosAsync.hasError && puntos.isEmpty) ...<Widget>[
                ErrorRetry(
                  message: puntosAsync.error is ApiException
                      ? (puntosAsync.error! as ApiException).message
                      : 'No se pudieron cargar los puntos de reciclaje.',
                  onRetry: () => ref.invalidate(puntosAdminProvider),
                ),
                const SizedBox(height: 12),
              ],
              EcoMap(
                semanticLabel:
                    'Mapa de Temuco con ${flota.camiones.length} camiones y '
                    '${puntos.length} puntos de reciclaje',
                onMapTap: _modoNuevoPunto ? _abrirCrearEn : null,
                marcadores: <MapaMarcador>[
                  for (final PuntoReciclaje p in puntos)
                    _marcadorPunto(context, p),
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
                  for (final CamionEnMapa c in flota.camiones)
                    MapaMarcador(
                      posicion: c.posicion,
                      descripcion:
                          'Camión ${c.patente} · ${c.chofer} · '
                          '${c.velocidadKmh.toStringAsFixed(0)} km/h',
                      fondo: c.enRuta ? scheme.primary : scheme.outline,
                      texto: c.enRuta ? scheme.onPrimary : scheme.surface,
                      borde: scheme.surface,
                      icono: Icons.local_shipping_rounded,
                      destacado: true,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              LeyendaLlenado(
                extras: <Widget>[
                  _LeyendaCamion(
                    color: scheme.primary,
                    texto: 'Camión en ruta',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SelectorLista(
          camiones: flota.camiones.length,
          contenedores: puntos.length,
        ),
        const SizedBox(height: 12),
        switch (ref.watch(listaMapaProvider)) {
          ListaMapa.camiones => _ListaCamiones(camiones: flota.camiones),
          ListaMapa.contenedores => _ListaPuntos(
            puntos: puntos,
            onTapPunto: (PuntoReciclaje p) =>
                showPuntoDetalleDialog(context, punto: p, esAdmin: true),
          ),
        },
      ],
    );
  }

  MapaMarcador _marcadorPunto(BuildContext context, PuntoReciclaje p) {
    final scheme = Theme.of(context).colorScheme;
    if (!p.activo) {
      return MapaMarcador(
        posicion: p.posicion,
        descripcion: '${p.nombre} (inactivo)',
        fondo: scheme.surfaceContainerHighest,
        texto: scheme.onSurfaceVariant,
        borde: scheme.outline,
        icono: Icons.delete_outline_rounded,
        onTap: () => showPuntoDetalleDialog(context, punto: p, esAdmin: true),
      );
    }
    final colores = coloresLlenado(context, p.estadoLlenado);
    return MapaMarcador(
      posicion: p.posicion,
      descripcion:
          '${p.nombre}: ${p.estadoLlenado.etiqueta} ${p.porcentajeLlenado} %'
          '${p.tieneSensor ? ' · IoT' : ''}',
      fondo: colores.fondo,
      texto: colores.texto,
      borde: colores.borde,
      icono: p.tipoPunto == TipoPunto.condominio
          ? Icons.apartment_rounded
          : Icons.delete_outline_rounded,
      onTap: () => showPuntoDetalleDialog(context, punto: p, esAdmin: true),
    );
  }
}

class _LeyendaCamion extends StatelessWidget {
  const _LeyendaCamion({required this.color, required this.texto});

  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.local_shipping_rounded, size: 18, color: scheme.onPrimary),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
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
  const _ListaCamiones({required this.camiones});

  final List<CamionEnMapa> camiones;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _GrillaTarjetas(
      children: <Widget>[
        for (final CamionEnMapa c in camiones)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EcoCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.local_shipping_rounded,
                        color: c.enRuta ? scheme.primary : scheme.outline,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${c.patente} · ${c.chofer}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.enRuta
                        ? '${c.velocidadKmh.toStringAsFixed(0)} km/h · '
                              'paradas ${c.paradasAtendidas} de ${c.paradasTotales} · '
                              'GPS ${horaLarga(c.ultimaActualizacion)}'
                        : 'En planta · último GPS ${horaCorta(c.ultimaActualizacion)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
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
      ],
    );
  }
}

class _ListaPuntos extends StatelessWidget {
  const _ListaPuntos({required this.puntos, required this.onTapPunto});

  final List<PuntoReciclaje> puntos;
  final ValueChanged<PuntoReciclaje> onTapPunto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    if (puntos.isEmpty) {
      return const EcoCard(
        padding: EdgeInsets.all(20),
        child: Text(
          'Aún no hay puntos de reciclaje registrados. Usa «Nuevo punto» para '
          'ubicar uno en el mapa.',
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
                child: InkWell(
                  onTap: () => onTapPunto(p),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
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
                            EstadoLlenadoBadge(
                              estado: p.estadoLlenado,
                              sufijo: '· ${p.porcentajeLlenado} %',
                            ),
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
