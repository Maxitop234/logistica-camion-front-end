import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../../core/config/mapa_config.dart';
import '../../../core/widgets/capa_teselas.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Mini mapa fijo que compara la calle planificada (tenue, punteada en la
/// leyenda) con la que tomó el camión (línea sólida).
class MiniMapaDesvio extends StatelessWidget {
  const MiniMapaDesvio({
    super.key,
    required this.planificada,
    required this.real,
    this.alto = 180,
  });

  final List<GeoPunto> planificada;
  final List<GeoPunto> real;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final todos = <LatLng>[
      for (final GeoPunto p in <GeoPunto>[...planificada, ...real])
        LatLng(p.latitud, p.longitud),
    ];
    if (todos.length < 2) {
      return SizedBox(
        height: alto,
        child: const Center(child: Text('Sin trazado para mostrar.')),
      );
    }
    List<LatLng> puntos(List<GeoPunto> l) => <LatLng>[
      for (final GeoPunto p in l) LatLng(p.latitud, p.longitud),
    ];
    return Semantics(
      label: 'Mini mapa: calle planificada y calle que tomó el camión',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: alto,
          child: FlutterMap(
            options: MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: todos,
                padding: const EdgeInsets.all(24),
                maxZoom: 18,
              ),
              backgroundColor: scheme.surfaceContainerHighest,
              cameraConstraint: MapaConfig.restriccion,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.none,
              ),
            ),
            children: <Widget>[
              const CapaTeselas(),
              PolylineLayer(
                polylines: <Polyline>[
                  if (planificada.length >= 2)
                    Polyline(
                      points: puntos(planificada),
                      strokeWidth: 6,
                      color: scheme.error.withValues(alpha: 0.5),
                    ),
                  if (real.length >= 2)
                    Polyline(
                      points: puntos(real),
                      strokeWidth: 5,
                      color: scheme.primary,
                      borderStrokeWidth: 2,
                      borderColor: scheme.surface,
                    ),
                ],
              ),
              const Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: AtribucionMapa(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Leyenda del mini mapa.
class LeyendaMiniMapa extends StatelessWidget {
  const LeyendaMiniMapa({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget item(Color c, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 22, height: 6, color: c),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 14)),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: <Widget>[
        item(scheme.error.withValues(alpha: 0.5), 'Calle planificada'),
        item(scheme.primary, 'Calle que tomaste'),
      ],
    );
  }
}
