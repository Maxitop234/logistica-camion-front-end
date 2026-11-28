import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../desvios/application/desvios_notifiers.dart';
import '../../desvios/domain/desvio.dart';
import '../domain/estado_llenado.dart';
import '../domain/planta.dart';
import '../domain/polyline.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'mapa_extremos.dart';

/// Recorrido a dibujar: la polilínea de la ruta si viene; si no, la
/// planta, las paradas en orden y el regreso a la planta.
List<GeoPunto> trazadoDeRuta(RutaActiva ruta, {bool incluirPlanta = true}) {
  final codificada = ruta.encodedPolyline;
  if (codificada != null && codificada.isNotEmpty) {
    try {
      final puntos = decodePolyline(codificada);
      if (puntos.length >= 2) {
        return puntos;
      }
    } on FormatException {
      // Polilínea inválida: se usan las paradas.
    }
  }
  if (ruta.estado == EstadoRuta.pendienteUbicacion) {
    return const <GeoPunto>[];
  }
  return <GeoPunto>[
    ?ruta.origen?.punto,
    for (final Parada p in ruta.paradas) p.ubicacion,
    if (incluirPlanta) ruta.destino?.punto ?? plantaTerranova,
  ];
}

/// Marcador numerado de una parada, coloreado por su estado de llenado.
MapaMarcador marcadorParada(
  BuildContext context,
  Parada p, {
  bool destacada = false,
  String? estadoTexto,
}) {
  final estado = p.recolectada ? EstadoLlenado.vacio : p.estadoLlenadoInicial;
  final c = coloresLlenado(context, estado);
  return MapaMarcador(
    posicion: p.ubicacion,
    descripcion:
        'Parada ${p.orden}: ${p.nombre}'
        '${estadoTexto == null ? '' : ' ($estadoTexto)'}',
    fondo: c.fondo,
    texto: c.texto,
    borde: c.borde,
    etiqueta: '${p.orden}',
    destacado: destacada,
  );
}

/// Detalle de una ruta: resumen, mapa y paradas ordenadas. Si la ruta está en
/// curso o terminada compara el recorrido planificado con la traza real.
class RutaDetalle extends ConsumerWidget {
  const RutaDetalle({super.key, required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final conSeguimiento =
        ruta.estado == EstadoRuta.enCurso ||
        ruta.estado == EstadoRuta.completada;
    final seguimiento = conSeguimiento
        ? ref
              .watch(
                seguimientoRutaProvider((
                  rutaId: ruta.id,
                  enCurso: ruta.estado == EstadoRuta.enCurso,
                )),
              )
              .value
        : null;
    final comparar = seguimiento != null && seguimiento.hayTraza;
    final reales = seguimiento?.traza.puntosReales ?? const <GeoPunto>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ResumenRutaChips(ruta: ruta),
        const SizedBox(height: 8),
        Text(textoExtremos(ruta), style: const TextStyle(fontSize: 14)),
        const SizedBox(height: 16),
        EcoMap(
          semanticLabel: 'Mapa de la ruta ${ruta.id}',
          trazado: comparar ? const <GeoPunto>[] : trazadoDeRuta(ruta),
          trazadosTenues: comparar
              ? seguimiento.noSeguidos
              : const <List<GeoPunto>>[],
          trazadoReal: comparar ? reales : const <GeoPunto>[],
          marcadores: <MapaMarcador>[
            marcadorPlanta(context),
            if (ruta.origen?.punto case final GeoPunto o)
              marcadorExtremo(context, o, destino: false),
            if (ruta.destino case ExtremoRuta(tipo: 'manual', punto: final d?))
              marcadorExtremo(context, d, destino: true),
            for (final Parada p in ruta.paradas) marcadorParada(context, p),
            if (comparar && ruta.estado == EstadoRuta.enCurso)
              MapaMarcador(
                posicion: reales.last,
                descripcion:
                    'Posición actual del camión ${ruta.camionPatente ?? ''}'
                        .trim(),
                fondo: scheme.primary,
                texto: scheme.onPrimary,
                borde: scheme.onPrimary,
                icono: Icons.local_shipping_rounded,
                destacado: true,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          comparar
              ? 'Línea azul: recorrido real del camión. Rojo tenue: parte de '
                    'lo planificado que no se recorrió o no se siguió.'
              : ruta.estado == EstadoRuta.pendienteUbicacion
              ? 'El orden y el recorrido se calculan cuando se conozca el '
                    'origen.'
              : 'Mapa OpenStreetMap. El recorrido termina en el destino.',
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
        if (seguimiento != null && seguimiento.desvios.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Desvíos detectados (${seguimiento.desvios.length})',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final DesvioRuta d in seguimiento.desvios)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${horaCorta(d.inicio)} · ${d.distanciaM} m fuera de ruta '
                '(hasta ${d.maxSeparacionM} m) · '
                '${d.motivo?.etiqueta ?? 'sin motivo informado'}'
                '${d.motivoTexto == null ? '' : ': ${d.motivoTexto}'}',
                style: const TextStyle(fontSize: 14),
              ),
            ),
        ],
        const SizedBox(height: 16),
        Text(
          'Paradas en orden',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (ruta.paradas.isEmpty)
          const Text('La ruta no tiene paradas: no hay puntos listos.')
        else
          for (final Parada p in ruta.paradas) _ParadaFila(parada: p),
      ],
    );
  }
}

/// Chips con los números de la ruta.
class ResumenRutaChips extends StatelessWidget {
  const ResumenRutaChips({super.key, required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        if (ruta.camionPatente != null)
          EcoInfoChip(
            icon: Icons.local_shipping_outlined,
            label: 'Camión ${ruta.camionPatente}',
          ),
        if (ruta.choferNombre != null)
          EcoInfoChip(icon: Icons.badge_outlined, label: ruta.choferNombre!),
        EcoInfoChip(
          icon: Icons.pin_drop_outlined,
          label: ruta.paradas.isEmpty
              ? '${ruta.totalParadas} paradas'
              : '${ruta.recolectadas} de ${ruta.totalParadas} paradas atendidas',
        ),
        if (ruta.distanciaKm != null)
          EcoInfoChip(
            icon: Icons.straighten_rounded,
            label: '${ruta.distanciaKm!.toStringAsFixed(1)} km',
          ),
        if (ruta.duracionMin != null)
          EcoInfoChip(
            icon: Icons.schedule_rounded,
            label: '${ruta.duracionMin} min estimados',
          ),
        if (ruta.totalPuntosEvaluados > 0)
          EcoInfoChip(
            icon: Icons.savings_outlined,
            label:
                '${ruta.puntosExcluidos} de ${ruta.totalPuntosEvaluados} puntos '
                'excluidos (${ruta.porcentajeExcluidos.toStringAsFixed(0)} %)',
          ),
      ],
    );
  }
}

class _ParadaFila extends StatelessWidget {
  const _ParadaFila({required this.parada});

  final Parada parada;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = parada;
    final detalle = <String>[
      if (p.distanciaTramoKm != null)
        '${p.distanciaTramoKm!.toStringAsFixed(1)} km',
      if (p.duracionTramoMin != null) '~${p.duracionTramoMin} min',
      if (p.horaEstimada != null)
        'llegada estimada ${horaCorta(p.horaEstimada!)}',
      if (p.horaReal != null) 'recolectado ${horaCorta(p.horaReal!)}',
      if (p.horaReal == null) p.estado.etiqueta.toLowerCase(),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: EcoCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${p.orden}. ${p.nombre}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            if (p.direccion.isNotEmpty)
              Text(
                p.direccion,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                EstadoLlenadoBadge(estado: p.estadoLlenadoInicial),
                Text(
                  detalle,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
