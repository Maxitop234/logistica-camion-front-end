import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../licencia/domain/licencia_chofer.dart';
import '../application/notificaciones_chofer_notifier.dart';
import '../domain/notificacion_chofer.dart';

/// Campana de notificaciones del chofer con contador de avisos sin leer.
class NotificacionesChoferButton extends ConsumerWidget {
  const NotificacionesChoferButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noLeidas =
        ref.watch(notificacionesChoferProvider).value?.noLeidasCount ?? 0;
    return IconButton(
      tooltip: noLeidas > 0
          ? 'Notificaciones ($noLeidas sin leer)'
          : 'Notificaciones',
      icon: Badge.count(
        count: noLeidas,
        isLabelVisible: noLeidas > 0,
        largeSize: 22,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () => showNotificacionesChoferDialog(context),
    );
  }
}

/// Abre el panel de notificaciones del chofer.
Future<void> showNotificacionesChoferDialog(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _NotificacionesChoferDialog(),
    );

class _NotificacionesChoferDialog extends ConsumerStatefulWidget {
  const _NotificacionesChoferDialog();

  @override
  ConsumerState<_NotificacionesChoferDialog> createState() =>
      _NotificacionesChoferDialogState();
}

class _NotificacionesChoferDialogState
    extends ConsumerState<_NotificacionesChoferDialog> {
  int? _procesandoId;
  bool _marcandoTodas = false;

  Future<void> _marcarLeida(NotificacionChofer notificacion) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoId = notificacion.id);
    try {
      await ref
          .read(notificacionesChoferProvider.notifier)
          .marcarLeida(notificacion.id);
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

  Future<void> _marcarTodas() async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _marcandoTodas = true);
    try {
      await ref.read(notificacionesChoferProvider.notifier).marcarTodasLeidas();
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _marcandoTodas = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estadoAsync = ref.watch(notificacionesChoferProvider);
    final estado = estadoAsync.value;
    final lista = estado?.notificaciones ?? const <NotificacionChofer>[];
    final noLeidas = estado?.noLeidasCount ?? 0;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 8, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Mis notificaciones',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar notificaciones',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: () =>
                        ref.invalidate(notificacionesChoferProvider),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (noLeidas > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _marcandoTodas ? null : _marcarTodas,
                    icon: const Icon(Icons.done_all_rounded),
                    label: const Text('Marcar todas como leídas'),
                  ),
                ),
              ),
            const Divider(height: 1),
            Flexible(
              child: estadoAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (Object e, StackTrace _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: ErrorRetry(
                    message: e is ApiException
                        ? e.message
                        : 'No se pudieron cargar tus notificaciones.',
                    onRetry: () => ref.invalidate(notificacionesChoferProvider),
                  ),
                ),
                data: (_) => lista.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child: Text(
                            'No tienes notificaciones por el momento.',
                            style: TextStyle(fontSize: 15),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(20),
                        shrinkWrap: true,
                        itemCount: lista.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int i) {
                          final n = lista[i];
                          return _TarjetaNotificacionChofer(
                            notificacion: n,
                            ocupada: _procesandoId == n.id || _marcandoTodas,
                            onMarcarLeida: () => _marcarLeida(n),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaNotificacionChofer extends StatelessWidget {
  const _TarjetaNotificacionChofer({
    required this.notificacion,
    required this.ocupada,
    required this.onMarcarLeida,
  });

  final NotificacionChofer notificacion;
  final bool ocupada;
  final VoidCallback onMarcarLeida;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (
      IconData icono,
      Color fondoIcono,
      Color fgIcono,
    ) = switch (notificacion.tipo) {
      'licencia_verificada' ||
      'cuenta_reactivada' ||
      'borrado_aprobado' ||
      'punto_aprobado' => (
        Icons.check_circle_outline_rounded,
        eco.exitoContenedor,
        eco.onExitoContenedor,
      ),
      'licencia_desverificada' || 'licencia_destrabada' => (
        Icons.info_outline_rounded,
        eco.infoContenedor,
        eco.onInfoContenedor,
      ),
      'licencia_rechazada' => (
        Icons.gpp_bad,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      'borrado_rechazado' || 'reactivacion_rechazada' || 'punto_rechazado' => (
        Icons.cancel_outlined,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      _ => (
        Icons.notifications_none_rounded,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
    };

    return EcoCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: fondoIcono,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: fgIcono, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          notificacion.titulo,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        if (!notificacion.leida)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: eco.infoContenedor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Nueva',
                              style: TextStyle(
                                color: eco.onInfoContenedor,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (notificacion.createdAt != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        fechaHoraLocal(notificacion.createdAt!),
                        style: TextStyle(
                          fontSize: 14,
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
          Text(notificacion.mensaje, style: const TextStyle(fontSize: 15)),
          if (!notificacion.leida) ...<Widget>[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: ocupada ? null : onMarcarLeida,
                icon: const Icon(Icons.done_rounded),
                label: const Text('Marcar como leída'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
