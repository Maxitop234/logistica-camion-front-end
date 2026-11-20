import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/providers.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/domain/estado_llenado.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/location_broadcaster_notifier.dart';
import '../application/ruta_activa_notifier.dart';

/// Pide confirmación (con observaciones opcionales) y registra la recolección
/// de [parada] en la cola offline.
Future<void> confirmarRecoleccion(
  BuildContext context,
  WidgetRef ref,
  Parada parada,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final zoom = EcoZoomScope.of(context);
  final observaciones = await showEcoDialog<String>(
    context: context,
    builder: (BuildContext ctx) => _ConfirmarRecoleccionDialog(parada: parada),
  );
  if (observaciones == null) {
    return;
  }
  try {
    await ref
        .read(rutaActivaProvider.notifier)
        .marcarRecolectada(
          parada,
          observaciones: observaciones.trim().isEmpty
              ? null
              : observaciones.trim(),
        );
    ref.read(locationBroadcasterProvider.notifier).llegoAParada();
    showEcoSnackBar(
      messenger,
      'Parada ${parada.orden} registrada como recolectada.',
      zoom: zoom,
    );
  } on ApiException catch (e) {
    showEcoSnackBar(messenger, e.message, zoom: zoom);
  }
}

class _ConfirmarRecoleccionDialog extends StatefulWidget {
  const _ConfirmarRecoleccionDialog({required this.parada});

  final Parada parada;

  @override
  State<_ConfirmarRecoleccionDialog> createState() =>
      _ConfirmarRecoleccionDialogState();
}

class _ConfirmarRecoleccionDialogState
    extends State<_ConfirmarRecoleccionDialog> {
  final TextEditingController _obs = TextEditingController();

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.parada;
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Confirmar recolección'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Parada ${p.orden} · ${p.nombre}'),
              const SizedBox(height: 6),
              Text(
                'El contenedor quedará como vacío. Se guarda en el teléfono y se '
                'envía al servidor cuando haya señal.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _obs,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observaciones',
                  helperText: 'Opcional',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_obs.text),
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}

/// Texto del estado de una parada, incluido si espera sincronización.
String estadoParadaTexto(Parada p) {
  if (p.recolectada) {
    final hora = p.horaReal == null ? '' : ' a las ${horaCorta(p.horaReal!)}';
    return p.pendienteSincronizar
        ? 'Recolectada$hora · por sincronizar'
        : 'Recolectada$hora · sincronizada';
  }
  if (p.estado == EstadoParada.omitido) {
    return 'Omitida';
  }
  final eta = p.horaEstimada == null
      ? ''
      : ' · llegada estimada ${horaCorta(p.horaEstimada!)}';
  final tramo = <String>[
    if (p.distanciaTramoKm != null)
      '${p.distanciaTramoKm!.toStringAsFixed(1)} km',
    if (p.duracionTramoMin != null) '~${p.duracionTramoMin} min',
  ].join(' · ');
  return tramo.isEmpty ? 'Pendiente$eta' : 'Pendiente$eta · $tramo';
}

/// Tarjeta de una parada con su estado y el botón para registrarla.
class ParadaCard extends ConsumerWidget {
  const ParadaCard({
    super.key,
    required this.parada,
    required this.puedeRegistrar,
  });

  final Parada parada;

  /// `true` si la ruta está en curso (solo así se registran recolecciones).
  final bool puedeRegistrar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final p = parada;
    return EcoCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  p.recolectada
                      ? (p.pendienteSincronizar
                            ? Icons.cloud_upload_outlined
                            : Icons.check_circle_rounded)
                      : Icons.radio_button_unchecked_rounded,
                  color: p.recolectada ? eco.exito : scheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${p.orden}. ${p.nombre}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    if (p.direccion.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        p.direccion,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      estadoParadaTexto(p),
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (p.observaciones != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'Obs.: ${p.observaciones}',
                        style: TextStyle(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              EstadoLlenadoBadge(
                estado: p.recolectada
                    ? EstadoLlenado.vacio
                    : p.estadoLlenadoInicial,
              ),
              if (!p.recolectada)
                OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final zoom = EcoZoomScope.of(context);
                    final ok = await ref.read(abrirGpsExternoProvider)(
                      p.ubicacion.latitud,
                      p.ubicacion.longitud,
                      p.nombre,
                    );
                    if (!ok) {
                      showEcoSnackBar(
                        messenger,
                        'No se pudo abrir la aplicación de GPS.',
                        zoom: zoom,
                      );
                    }
                  },
                  icon: const Icon(Icons.navigation_outlined),
                  label: const Text('Abrir en GPS'),
                ),
              if (!p.recolectada && puedeRegistrar)
                FilledButton.icon(
                  onPressed: () => confirmarRecoleccion(context, ref, p),
                  icon: const Icon(Icons.task_alt_rounded),
                  label: const Text('Recolectado'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
