import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_schematic_map.dart';
import '../application/fleet_map_polling_notifier.dart';
import '../application/lista_mapa_notifier.dart';
import '../domain/flota_en_vivo.dart';

/// Sección "Mapa" del administrador: camiones y contenedores en tiempo real.
/// Por ahora con datos simulados (sin GPS ni sensores conectados).
class FlotaEnVivoSection extends ConsumerWidget {
  const FlotaEnVivoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flota = ref.watch(fleetMapPollingProvider);
    final scheme = Theme.of(context).colorScheme;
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
                  'Listos para recolectar: ${flota.contenedoresListos} / '
                  '${flota.contenedores.length}',
            ),
            EcoInfoChip(
              icon: Icons.timer_outlined,
              label:
                  'Actualizado ${horaLarga(flota.actualizadoEn)} · cada '
                  '${intervaloPollingFlota.inSeconds} s',
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  ref.read(fleetMapPollingProvider.notifier).actualizar(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualizar'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        EcoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              EcoSchematicMap(
                semanticLabel:
                    'Mapa de Temuco con ${flota.camiones.length} camiones y '
                    '${flota.contenedores.length} contenedores',
                marcadores: <MapaMarcador>[
                  for (final ContenedorIot c in flota.contenedores)
                    _marcadorContenedor(context, c),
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
          contenedores: flota.contenedores.length,
        ),
        const SizedBox(height: 12),
        switch (ref.watch(listaMapaProvider)) {
          ListaMapa.camiones => _ListaCamiones(camiones: flota.camiones),
          ListaMapa.contenedores => _ListaContenedores(
            contenedores: flota.contenedores,
          ),
        },
      ],
    );
  }

  MapaMarcador _marcadorContenedor(BuildContext context, ContenedorIot c) {
    final colores = coloresLlenado(context, c.estado);
    return MapaMarcador(
      posicion: c.posicion,
      descripcion:
          '${c.nombre}: ${c.estado.etiqueta} ${c.porcentaje} %'
          '${c.falla ? ' (sensor sin reportar)' : ''}',
      fondo: colores.fondo,
      texto: colores.texto,
      borde: colores.borde,
      icono: c.falla ? Icons.sensors_off_rounded : Icons.delete_outline_rounded,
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

class _ListaContenedores extends StatelessWidget {
  const _ListaContenedores({required this.contenedores});

  final List<ContenedorIot> contenedores;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ordenados = <ContenedorIot>[...contenedores]
      ..sort((ContenedorIot a, ContenedorIot b) => b.porcentaje - a.porcentaje);
    return _GrillaTarjetas(
      children: <Widget>[
        for (final ContenedorIot c in ordenados)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EcoCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    c.nombre,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.direccion,
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: c.porcentaje / 100,
                      minHeight: 8,
                      color: coloresLlenado(context, c.estado).borde,
                      backgroundColor: scheme.surfaceContainerHighest,
                      semanticsLabel: 'Llenado de ${c.nombre}',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      EstadoLlenadoBadge(
                        estado: c.estado,
                        sufijo: '· ${c.porcentaje} %',
                      ),
                      if (c.falla)
                        EcoStatusBadge(label: 'Sensor sin reportar', ok: false),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${c.tipoSensor} · batería ${c.bateriaVoltaje.toStringAsFixed(2)} V · '
                    'última lectura ${horaCorta(c.ultimoHeartbeat)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: c.falla
                          ? context.eco.pendiente
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
