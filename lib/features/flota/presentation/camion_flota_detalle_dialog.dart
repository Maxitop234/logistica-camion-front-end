import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../data/flota_repository.dart';
import '../domain/flota_en_vivo.dart';

/// Abre el detalle en vivo de un camión desde el mapa del administrador.
Future<void> showCamionFlotaDetalleDialog(
  BuildContext context, {
  required CamionEnMapa camion,
  required ValueChanged<TrazaRuta> onVerTrazaEnMapa,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) => _CamionFlotaDetalleDialog(
    camion: camion,
    onVerTrazaEnMapa: onVerTrazaEnMapa,
  ),
);

/// Insignia de estado de señal GPS (`En línea`, `Señal atrasada`, `Sin señal`).
class EstadoSenalBadge extends StatelessWidget {
  const EstadoSenalBadge({super.key, required this.estado});

  final EstadoSenalGps estado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (Color fondo, Color texto, IconData icono) = switch (estado) {
      EstadoSenalGps.enLinea => (
        eco.exitoContenedor,
        eco.onExitoContenedor,
        Icons.wifi_tethering_rounded,
      ),
      EstadoSenalGps.atrasada => (
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.wifi_tethering_error_rounded,
      ),
      EstadoSenalGps.sinSenal => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.wifi_tethering_off_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 16, color: texto),
          const SizedBox(width: 6),
          Text(
            estado.etiqueta,
            style: TextStyle(
              color: texto,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _CamionFlotaDetalleDialog extends ConsumerStatefulWidget {
  const _CamionFlotaDetalleDialog({
    required this.camion,
    required this.onVerTrazaEnMapa,
  });

  final CamionEnMapa camion;
  final ValueChanged<TrazaRuta> onVerTrazaEnMapa;

  @override
  ConsumerState<_CamionFlotaDetalleDialog> createState() =>
      _CamionFlotaDetalleDialogState();
}

class _CamionFlotaDetalleDialogState
    extends ConsumerState<_CamionFlotaDetalleDialog> {
  bool _cargandoTraza = false;
  String? _error;

  Future<void> _cargarYMostrarTraza() async {
    final rutaId = widget.camion.rutaActivaId;
    if (rutaId == null) {
      return;
    }
    setState(() {
      _cargandoTraza = true;
      _error = null;
    });
    try {
      final traza = await ref
          .read(flotaRepositoryProvider)
          .obtenerTraza(rutaId);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      widget.onVerTrazaEnMapa(traza);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _cargandoTraza = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.camion;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text('Camión ${c.patente}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (c.marca.isNotEmpty || c.modelo.isNotEmpty) ...<Widget>[
                Text(
                  '${c.marca} ${c.modelo}'.trim(),
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: c.enRuta
                          ? eco.infoContenedor
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      c.enRuta ? 'En ruta' : 'En planta',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.enRuta
                            ? eco.onInfoContenedor
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  EstadoSenalBadge(estado: c.estadoSenal),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  EcoChoferAvatar(
                    config: c.choferAvatar,
                    size: 52,
                    semanticLabel: 'Avatar de ${c.chofer}',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Chofer asignado',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          c.chofer,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  EcoInfoChip(
                    icon: Icons.speed_rounded,
                    label: '${c.velocidadKmh.toStringAsFixed(0)} km/h',
                  ),
                  EcoInfoChip(
                    icon: Icons.schedule_rounded,
                    label: c.descripcionAntiguedad,
                  ),
                  if (c.posicion case final GeoPunto pos?)
                    EcoInfoChip(
                      icon: Icons.my_location_rounded,
                      label: coordenada(pos.latitud, pos.longitud),
                    ),
                  if (c.rutaActivaId != null)
                    EcoInfoChip(
                      icon: Icons.route_rounded,
                      label:
                          '${c.distanciaRealKm.toStringAsFixed(1)} km reales'
                          '${c.distanciaEstimadaKm != null ? ' / ${c.distanciaEstimadaKm!.toStringAsFixed(1)} km est.' : ''}',
                    ),
                ],
              ),
              if (c.enRuta && c.paradasTotales > 0) ...<Widget>[
                const SizedBox(height: 14),
                Text(
                  'Avance de paradas: ${c.paradasAtendidas} de ${c.paradasTotales}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: c.paradasAtendidas / c.paradasTotales,
                    minHeight: 8,
                    backgroundColor: scheme.surfaceContainerHighest,
                    semanticsLabel: 'Avance de paradas de ${c.patente}',
                  ),
                ),
              ],
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(fontSize: 14, color: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _cargandoTraza ? null : () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
        if (c.rutaActivaId != null)
          FilledButton.icon(
            onPressed: _cargandoTraza ? null : _cargarYMostrarTraza,
            icon: _cargandoTraza
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.timeline_rounded),
            label: const Text('Ver traza real'),
          ),
      ],
    );
  }
}
