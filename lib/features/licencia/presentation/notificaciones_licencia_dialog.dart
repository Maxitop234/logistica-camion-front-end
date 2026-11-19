import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/licencia_notifiers.dart';
import '../domain/licencia_chofer.dart';

/// Botón de campana en la cabecera del administrador con contador de
/// solicitudes pendientes de borrado de licencia.
class NotificacionesLicenciaButton extends ConsumerWidget {
  const NotificacionesLicenciaButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendientes =
        ref.watch(notificacionesLicenciaProvider).value?.pendientesCount ?? 0;
    return IconButton(
      tooltip: pendientes > 0
          ? 'Notificaciones ($pendientes pendientes)'
          : 'Notificaciones',
      icon: Badge.count(
        count: pendientes,
        isLabelVisible: pendientes > 0,
        largeSize: 22,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => showNotificacionesLicenciaDialog(context),
    );
  }
}

/// Abre el panel de notificaciones de solicitudes de borrado de licencia.
Future<void> showNotificacionesLicenciaDialog(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _NotificacionesLicenciaDialog(),
    );

class _NotificacionesLicenciaDialog extends ConsumerStatefulWidget {
  const _NotificacionesLicenciaDialog();

  @override
  ConsumerState<_NotificacionesLicenciaDialog> createState() =>
      _NotificacionesLicenciaDialogState();
}

class _NotificacionesLicenciaDialogState
    extends ConsumerState<_NotificacionesLicenciaDialog> {
  int? _procesandoId;

  Future<void> _aprobar(SolicitudBorradoLicencia solicitud) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoId = solicitud.id);
    try {
      await ref
          .read(notificacionesLicenciaProvider.notifier)
          .aprobar(solicitud.id);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Borrado habilitado para ${solicitud.choferNombre ?? 'el chofer'}.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoId = null);
      }
    }
  }

  Future<void> _rechazar(SolicitudBorradoLicencia solicitud) async {
    final respuesta = await showEcoDialog<String?>(
      context: context,
      builder: (BuildContext ctx) => _RechazarSolicitudDialog(
        choferNombre: solicitud.choferNombre ?? 'este chofer',
      ),
    );
    if (respuesta == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoId = solicitud.id);
    try {
      await ref
          .read(notificacionesLicenciaProvider.notifier)
          .rechazar(
            solicitud.id,
            respuestaAdmin: respuesta.trim().isEmpty ? null : respuesta.trim(),
          );
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Solicitud rechazada. El documento sigue bloqueado.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificaciones = ref.watch(notificacionesLicenciaProvider);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 8, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Notificaciones · Solicitudes de licencia',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar notificaciones',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () =>
                        ref.invalidate(notificacionesLicenciaProvider),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: notificaciones.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (Object e, StackTrace _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: ErrorRetry(
                    message: e is ApiException
                        ? e.message
                        : 'No se pudieron cargar las notificaciones.',
                    onRetry: () =>
                        ref.invalidate(notificacionesLicenciaProvider),
                  ),
                ),
                data: (NotificacionesLicencia data) {
                  if (data.solicitudes.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          'No hay solicitudes de borrado de licencia.',
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(20),
                    shrinkWrap: true,
                    itemCount: data.solicitudes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext context, int i) {
                      final s = data.solicitudes[i];
                      final ocupada = _procesandoId == s.id;
                      return EcoCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  s.choferNombre ?? 'Chofer #${s.choferId}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                _EstadoSolicitudBadge(solicitud: s),
                              ],
                            ),
                            if (s.choferEmail != null ||
                                s.createdAt != null) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                <String>[
                                  if (s.choferEmail != null) s.choferEmail!,
                                  if (s.choferLicenciaClase != null)
                                    'Clase ${s.choferLicenciaClase}',
                                  if (s.createdAt != null)
                                    fechaHoraLocal(s.createdAt!),
                                ].join(' · '),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              'Motivo: ${s.motivo}',
                              style: const TextStyle(fontSize: 15),
                            ),
                            if (s.respuestaAdmin != null &&
                                s.respuestaAdmin!.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                'Respuesta: ${s.respuestaAdmin}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (s.resueltaEn != null) ...<Widget>[
                              const SizedBox(height: 4),
                              Text(
                                'Resuelta el ${fechaHoraLocal(s.resueltaEn!)}'
                                '${s.resueltaPor != null ? ' por ${s.resueltaPor!.nombre}' : ''}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: s.esAprobada
                                      ? eco.exito
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (s.esPendiente) ...<Widget>[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: <Widget>[
                                  FilledButton.icon(
                                    onPressed: ocupada
                                        ? null
                                        : () => _aprobar(s),
                                    icon: const Icon(Icons.check_rounded),
                                    label: const Text('Aceptar'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: ocupada
                                        ? null
                                        : () => _rechazar(s),
                                    icon: const Icon(Icons.close_rounded),
                                    label: const Text('Rechazar'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EstadoSolicitudBadge extends StatelessWidget {
  const _EstadoSolicitudBadge({required this.solicitud});

  final SolicitudBorradoLicencia solicitud;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (Color fondo, Color texto) = switch (solicitud.estado) {
      'aprobada' => (eco.exitoContenedor, eco.onExitoContenedor),
      'rechazada' => (scheme.errorContainer, scheme.onErrorContainer),
      _ => (eco.pendienteContenedor, eco.onPendienteContenedor),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        solicitud.etiquetaEstado,
        style: TextStyle(
          color: texto,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _RechazarSolicitudDialog extends StatefulWidget {
  const _RechazarSolicitudDialog({required this.choferNombre});

  final String choferNombre;

  @override
  State<_RechazarSolicitudDialog> createState() =>
      _RechazarSolicitudDialogState();
}

class _RechazarSolicitudDialogState extends State<_RechazarSolicitudDialog> {
  final TextEditingController _respuesta = TextEditingController();

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rechazar solicitud'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'El documento de ${widget.choferNombre} seguirá bloqueado. '
              'Puedes dejar una observación opcional para el chofer:',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _respuesta,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observación (opcional)',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_respuesta.text),
          child: const Text('Rechazar solicitud'),
        ),
      ],
    );
  }
}
