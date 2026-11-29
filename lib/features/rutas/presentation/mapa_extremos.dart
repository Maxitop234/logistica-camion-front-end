import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../puntos/data/geocodificacion_repository.dart';
import '../domain/planta.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';

/// Nombre (OpenStreetMap, vía el servidor) de un lugar; null si no tiene.
final nombreLugarProvider = FutureProvider.autoDispose
    .family<String?, (double, double)>((ref, p) async {
      final r = await ref
          .watch(geocodificacionRepositoryProvider)
          .inversa(p.$1, p.$2);
      if (!r.tieneDatos) {
        return null;
      }
      return r.nombre?.isNotEmpty ?? false ? r.nombre : r.direccion;
    });

/// Nombre del lugar o, mientras no se conozca, sus coordenadas.
String nombreDeLugar(WidgetRef ref, GeoPunto p) =>
    ref.watch(nombreLugarProvider((p.latitud, p.longitud))).value ??
    '${p.latitud.toStringAsFixed(4)}, ${p.longitud.toStringAsFixed(4)}';

/// Marcador de la planta de Terranova.
MapaMarcador marcadorPlanta(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return MapaMarcador(
    posicion: plantaTerranova,
    descripcion: plantaTerranovaNombre,
    fondo: scheme.secondary,
    texto: scheme.onSecondary,
    borde: scheme.surface,
    icono: Icons.factory_rounded,
    destacado: true,
  );
}

/// Marcadores de un origen o destino elegido en el mapa o por GPS.
MapaMarcador marcadorExtremo(
  BuildContext context,
  GeoPunto punto, {
  required bool destino,
  String? de,
  String? lugar,
}) {
  final scheme = Theme.of(context).colorScheme;
  final eco = context.eco;
  return MapaMarcador(
    posicion: punto,
    descripcion:
        '${destino ? 'Destino' : 'Origen'}${de == null ? '' : ' de $de'}'
        '${lugar == null ? '' : ': $lugar'}',
    fondo: destino ? scheme.primary : eco.info,
    texto: destino ? scheme.onPrimary : scheme.surface,
    borde: scheme.surface,
    icono: destino ? Icons.flag_rounded : Icons.trip_origin_rounded,
  );
}

/// «Origen: … · Destino: …» de una ruta guardada.
String textoExtremos(RutaActiva ruta) {
  final origen = ruta.origen;
  final destino = ruta.destino;
  return 'Origen: ${origen?.nombre ?? 'sin registrar'} · '
      'Destino: ${destino == null || destino.tipo == 'planta' ? 'Planta Terranova' : destino.nombre ?? 'Punto elegido en el mapa'}';
}

/// Pide un punto del mapa; `null` si se cancela.
Future<GeoPunto?> elegirEnMapa(
  BuildContext context, {
  required String titulo,
  GeoPunto? inicial,
  bool destino = false,
}) {
  return showEcoDialog<GeoPunto>(
    context: context,
    builder: (BuildContext ctx) {
      GeoPunto? elegido = inicial;
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setState) => AlertDialog(
          title: Text(titulo),
          content: SizedBox(
            width: 640,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: <Widget>[
                  const Text('Toca el mapa para marcar el lugar.'),
                  EcoMap(
                    semanticLabel: titulo,
                    permitirPantallaCompleta: false,
                    onMapTap: (GeoPunto p) => setState(() => elegido = p),
                    marcadores: <MapaMarcador>[
                      marcadorPlanta(ctx),
                      if (elegido case final GeoPunto p)
                        marcadorExtremo(ctx, p, destino: destino),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: elegido == null
                  ? null
                  : () => Navigator.of(ctx).pop(elegido),
              child: const Text('Usar este punto'),
            ),
          ],
        ),
      );
    },
  );
}

/// Los dos selectores de un trayecto: origen (GPS del chofer o mapa) y destino
/// (planta o mapa).
class SelectorTrayecto extends ConsumerWidget {
  const SelectorTrayecto({
    super.key,
    required this.valor,
    required this.onCambio,
  });

  final Trayecto valor;
  final ValueChanged<Trayecto> onCambio;

  Future<void> _origen(BuildContext context, bool manual) async {
    if (!manual) {
      onCambio(Trayecto(destino: valor.destino));
      return;
    }
    final p = await elegirEnMapa(
      context,
      titulo: 'Origen de la ruta',
      inicial: valor.origen,
    );
    if (p != null) {
      onCambio(Trayecto(origen: p, destino: valor.destino));
    }
  }

  Future<void> _destino(BuildContext context, bool manual) async {
    if (!manual) {
      onCambio(Trayecto(origen: valor.origen));
      return;
    }
    final p = await elegirEnMapa(
      context,
      titulo: 'Destino de la ruta',
      inicial: valor.destino,
      destino: true,
    );
    if (p != null) {
      onCambio(Trayecto(origen: valor.origen, destino: p));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    Widget grupo(
      String titulo,
      String porDefecto,
      IconData icono,
      GeoPunto? punto,
      Future<void> Function(BuildContext, bool manual) elegir,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: <Widget>[
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
        SegmentedButton<bool>(
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: scheme.primary,
            selectedForegroundColor: scheme.onPrimary,
          ),
          segments: <ButtonSegment<bool>>[
            ButtonSegment<bool>(
              value: false,
              icon: Icon(icono),
              label: Text(porDefecto),
            ),
            const ButtonSegment<bool>(
              value: true,
              icon: Icon(Icons.add_location_alt_outlined),
              label: Text('Elegir en el mapa'),
            ),
          ],
          selected: <bool>{punto != null},
          onSelectionChanged: (Set<bool> s) => elegir(context, s.first),
        ),
        if (punto != null)
          Row(
            spacing: 8,
            children: <Widget>[
              const Icon(Icons.place_outlined, size: 18),
              Expanded(child: Text(nombreDeLugar(ref, punto))),
              TextButton(
                onPressed: () => elegir(context, true),
                child: const Text('Cambiar'),
              ),
            ],
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: <Widget>[
        grupo(
          'Origen',
          'GPS del chofer',
          Icons.my_location_rounded,
          valor.origen,
          _origen,
        ),
        grupo(
          'Destino',
          'Planta Terranova',
          Icons.factory_rounded,
          valor.destino,
          _destino,
        ),
      ],
    );
  }
}
