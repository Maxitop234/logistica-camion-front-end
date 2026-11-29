import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../choferes/domain/chofer.dart';
import '../../choferes/presentation/chofer_licencia_dialog.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../reactivacion/application/reactivacion_notifiers.dart';
import '../../reactivacion/domain/estado_cuenta_chofer.dart';
import '../../rutas/application/avisos_rutas_notifier.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/licencia_notifiers.dart';
import '../domain/licencia_chofer.dart';
import 'licencia_estado_badge.dart';

/// Botón de campana en la cabecera del administrador con contador combinado de
/// notificaciones pendientes (PDFs por revisar + solicitudes de borrado +
/// reactivación de cuentas + propuestas de nuevos puntos).
class NotificacionesLicenciaButton extends ConsumerWidget {
  const NotificacionesLicenciaButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendientesLicencia =
        ref.watch(notificacionesLicenciaProvider).value?.totalPendientesCount ??
        0;
    final pendientesReactivacion =
        ref.watch(notificacionesReactivacionProvider).value?.pendientesCount ??
        0;
    final pendientesPuntos =
        ref.watch(notificacionesPuntosProvider).value?.pendientesCount ?? 0;
    final rutasNuevas =
        ref.watch(avisosRutasProvider).value?.nuevas.length ?? 0;
    final total =
        pendientesLicencia +
        pendientesReactivacion +
        pendientesPuntos +
        rutasNuevas;
    return IconButton(
      tooltip: total > 0
          ? 'Notificaciones ($total pendientes)'
          : 'Notificaciones',
      icon: Badge.count(
        count: total,
        isLabelVisible: total > 0,
        largeSize: 22,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () {
        unawaited(showNotificacionesLicenciaDialog(context));
        unawaited(ref.read(avisosRutasProvider.notifier).marcarVistos());
      },
    );
  }
}

/// Abre el panel unificado de notificaciones del administrador.
Future<void> showNotificacionesLicenciaDialog(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _NotificacionesDialog(),
    );

class _NotificacionesDialog extends ConsumerStatefulWidget {
  const _NotificacionesDialog();

  @override
  ConsumerState<_NotificacionesDialog> createState() =>
      _NotificacionesDialogState();
}

class _NotificacionesDialogState extends ConsumerState<_NotificacionesDialog> {
  String? _procesandoKey;

  Future<void> _aprobarLicencia(SolicitudBorradoLicencia solicitud) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'lic_${solicitud.id}');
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
        setState(() => _procesandoKey = null);
      }
    }
  }

  Future<void> _rechazarLicencia(SolicitudBorradoLicencia solicitud) async {
    final respuesta = await showEcoDialog<String?>(
      context: context,
      builder: (BuildContext ctx) => _RechazarLicenciaDialog(
        choferNombre: solicitud.choferNombre ?? 'este chofer',
      ),
    );
    if (respuesta == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'lic_${solicitud.id}');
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
        setState(() => _procesandoKey = null);
      }
    }
  }

  Future<void> _aprobarReactivacion(
    SolicitudReactivacionChofer solicitud,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'reac_${solicitud.id}');
    try {
      await ref
          .read(notificacionesReactivacionProvider.notifier)
          .aprobar(solicitud.id);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Cuenta de ${solicitud.choferNombre ?? 'chofer'} reactivada.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoKey = null);
      }
    }
  }

  Future<void> _rechazarReactivacion(
    SolicitudReactivacionChofer solicitud,
  ) async {
    final motivoRechazo = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) => _RechazarReactivacionDialog(
        choferNombre: solicitud.choferNombre ?? 'este chofer',
      ),
    );
    if (motivoRechazo == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'reac_${solicitud.id}');
    try {
      await ref
          .read(notificacionesReactivacionProvider.notifier)
          .rechazar(solicitud.id, motivoRechazo: motivoRechazo);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Solicitud de reactivación rechazada.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoKey = null);
      }
    }
  }

  Future<void> _aprobarPunto(SolicitudPunto solicitud) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'pto_${solicitud.id}');
    try {
      await ref
          .read(notificacionesPuntosProvider.notifier)
          .aprobar(solicitud.id);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Punto «${solicitud.nombre}» aprobado y agregado al mapa.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoKey = null);
      }
    }
  }

  Future<void> _rechazarPunto(SolicitudPunto solicitud) async {
    final motivoRechazo = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) =>
          _RechazarSolicitudPuntoDialog(nombrePunto: solicitud.nombre),
    );
    if (motivoRechazo == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _procesandoKey = 'pto_${solicitud.id}');
    try {
      await ref
          .read(notificacionesPuntosProvider.notifier)
          .rechazar(solicitud.id, motivoRechazo: motivoRechazo);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Propuesta «${solicitud.nombre}» rechazada.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoKey = null);
      }
    }
  }

  void _refrescarTodo() {
    ref.invalidate(notificacionesLicenciaProvider);
    ref.invalidate(notificacionesReactivacionProvider);
    ref.invalidate(notificacionesPuntosProvider);
  }

  @override
  Widget build(BuildContext context) {
    final licAsync = ref.watch(notificacionesLicenciaProvider);
    final reacAsync = ref.watch(notificacionesReactivacionProvider);
    final puntosAsync = ref.watch(notificacionesPuntosProvider);
    final cargando =
        licAsync.isLoading || reacAsync.isLoading || puntosAsync.isLoading;
    final error = licAsync.error ?? reacAsync.error ?? puntosAsync.error;
    final licencias =
        licAsync.value?.solicitudes ?? const <SolicitudBorradoLicencia>[];
    final pendientesRevision =
        licAsync.value?.pendientesRevision ?? const <Chofer>[];
    final reactivaciones =
        reacAsync.value?.solicitudes ?? const <SolicitudReactivacionChofer>[];
    final solicitudesPunto =
        puntosAsync.value?.solicitudes ?? const <SolicitudPunto>[];
    final rutasGeneradas =
        ref.watch(avisosRutasProvider).value?.rutas ?? const <RutaActiva>[];

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 8, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Notificaciones · Solicitudes',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar notificaciones',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: _refrescarTodo,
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
              child: cargando
                  ? const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : error != null
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: ErrorRetry(
                        message: error is ApiException
                            ? error.message
                            : 'No se pudieron cargar las notificaciones.',
                        onRetry: _refrescarTodo,
                      ),
                    )
                  : licencias.isEmpty &&
                        reactivaciones.isEmpty &&
                        pendientesRevision.isEmpty &&
                        solicitudesPunto.isEmpty &&
                        rutasGeneradas.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          'No hay notificaciones pendientes ni históricas.',
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      shrinkWrap: true,
                      children: <Widget>[
                        if (rutasGeneradas.isNotEmpty) ...<Widget>[
                          Text(
                            'Rutas generadas desde el GPS '
                            '(${rutasGeneradas.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          for (final RutaActiva r in rutasGeneradas)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.alt_route_rounded),
                              title: Text(
                                r.estado == EstadoRuta.pendienteUbicacion
                                    ? 'La ruta #${r.id} quedó sin paradas'
                                    : 'La ruta #${r.id} ya está planificada',
                              ),
                              subtitle: Text(
                                '${r.choferNombre ?? 'Chofer'} · '
                                '${r.camionPatente ?? 'Sin camión'}'
                                '${r.avisoSeleccion == null ? '' : '\n${r.avisoSeleccion}'}',
                              ),
                            ),
                          const SizedBox(height: 10),
                        ],
                        if (solicitudesPunto.isNotEmpty) ...<Widget>[
                          Text(
                            'Propuestas de puntos (${solicitudesPunto.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          for (final SolicitudPunto s in solicitudesPunto)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _TarjetaSolicitudPunto(
                                solicitud: s,
                                ocupada: _procesandoKey == 'pto_${s.id}',
                                onAprobar: () => _aprobarPunto(s),
                                onRechazar: () => _rechazarPunto(s),
                              ),
                            ),
                        ],
                        if (pendientesRevision.isNotEmpty) ...<Widget>[
                          if (solicitudesPunto.isNotEmpty)
                            const SizedBox(height: 8),
                          Text(
                            'Licencias PDF por revisar (${pendientesRevision.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          for (final Chofer c in pendientesRevision)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _TarjetaRevisionPdf(
                                chofer: c,
                                onRevisar: () async {
                                  await showChoferLicenciaDialog(context, c);
                                  if (mounted) {
                                    _refrescarTodo();
                                  }
                                },
                              ),
                            ),
                        ],
                        if (reactivaciones.isNotEmpty) ...<Widget>[
                          if (pendientesRevision.isNotEmpty ||
                              solicitudesPunto.isNotEmpty)
                            const SizedBox(height: 8),
                          Text(
                            'Reactivación de cuentas (${reactivaciones.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          for (final SolicitudReactivacionChofer s
                              in reactivaciones)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _TarjetaReactivacion(
                                solicitud: s,
                                ocupada: _procesandoKey == 'reac_${s.id}',
                                onAprobar: () => _aprobarReactivacion(s),
                                onRechazar: () => _rechazarReactivacion(s),
                              ),
                            ),
                        ],
                        if (licencias.isNotEmpty) ...<Widget>[
                          if (reactivaciones.isNotEmpty ||
                              pendientesRevision.isNotEmpty ||
                              solicitudesPunto.isNotEmpty)
                            const SizedBox(height: 8),
                          Text(
                            'Borrado de licencia PDF (${licencias.length})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 10),
                          for (final SolicitudBorradoLicencia s in licencias)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _TarjetaLicencia(
                                solicitud: s,
                                ocupada: _procesandoKey == 'lic_${s.id}',
                                onAprobar: () => _aprobarLicencia(s),
                                onRechazar: () => _rechazarLicencia(s),
                              ),
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRevisionPdf extends StatelessWidget {
  const _TarjetaRevisionPdf({required this.chofer, required this.onRevisar});

  final Chofer chofer;
  final VoidCallback onRevisar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lic = chofer.licencia;
    final visual = LicenciaEstadoVisual.desde(context, lic);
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
                chofer.nombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              LicenciaEstadoBadge(licencia: lic),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            <String>[
              chofer.email,
              'Clase ${chofer.claseEtiqueta}',
              if (lic.subidaEn != null) fechaHoraLocal(lic.subidaEn!),
            ].join(' · '),
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          if (lic.archivoNombre != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Archivo: ${lic.archivoNombre}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: visual.fondo,
              foregroundColor: visual.primerPlano,
            ),
            onPressed: onRevisar,
            icon: Icon(visual.icono),
            label: const Text('Revisar PDF'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaReactivacion extends StatelessWidget {
  const _TarjetaReactivacion({
    required this.solicitud,
    required this.ocupada,
    required this.onAprobar,
    required this.onRechazar,
  });

  final SolicitudReactivacionChofer solicitud;
  final bool ocupada;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final s = solicitud;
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
              _EstadoBadge(estado: s.estado, etiqueta: s.etiquetaEstado),
            ],
          ),
          if (s.choferEmail != null || s.createdAt != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              <String>[
                if (s.choferEmail != null) s.choferEmail!,
                if (s.choferLicenciaClase != null)
                  'Clase ${s.choferLicenciaClase}',
                if (s.createdAt != null) fechaHoraLocal(s.createdAt!),
              ].join(' · '),
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ],
          if (s.motivoDesactivacion != null &&
              s.motivoDesactivacion!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Motivo de desactivación: ${s.motivoDesactivacion}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: scheme.error,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Motivo del chofer: ${s.motivo}',
            style: const TextStyle(fontSize: 15),
          ),
          if (s.motivoRechazo != null &&
              s.motivoRechazo!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Motivo del rechazo: ${s.motivoRechazo}',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ],
          if (s.resueltaEn != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Resuelta el ${fechaHoraLocal(s.resueltaEn!)}'
              '${s.resueltaPor != null ? ' por ${s.resueltaPor!.nombre}' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: s.esAprobada ? eco.exito : scheme.onSurfaceVariant,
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
                  onPressed: ocupada ? null : onAprobar,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Aceptar'),
                ),
                OutlinedButton.icon(
                  onPressed: ocupada ? null : onRechazar,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Rechazar'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TarjetaLicencia extends StatelessWidget {
  const _TarjetaLicencia({
    required this.solicitud,
    required this.ocupada,
    required this.onAprobar,
    required this.onRechazar,
  });

  final SolicitudBorradoLicencia solicitud;
  final bool ocupada;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final s = solicitud;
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
              _EstadoBadge(estado: s.estado, etiqueta: s.etiquetaEstado),
            ],
          ),
          if (s.choferEmail != null || s.createdAt != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              <String>[
                if (s.choferEmail != null) s.choferEmail!,
                if (s.choferLicenciaClase != null)
                  'Clase ${s.choferLicenciaClase}',
                if (s.createdAt != null) fechaHoraLocal(s.createdAt!),
              ].join(' · '),
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 10),
          Text('Motivo: ${s.motivo}', style: const TextStyle(fontSize: 15)),
          if (s.respuestaAdmin != null &&
              s.respuestaAdmin!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Respuesta: ${s.respuestaAdmin}',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ],
          if (s.resueltaEn != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Resuelta el ${fechaHoraLocal(s.resueltaEn!)}'
              '${s.resueltaPor != null ? ' por ${s.resueltaPor!.nombre}' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: s.esAprobada ? eco.exito : scheme.onSurfaceVariant,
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
                  onPressed: ocupada ? null : onAprobar,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Aceptar'),
                ),
                OutlinedButton.icon(
                  onPressed: ocupada ? null : onRechazar,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Rechazar'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.estado, required this.etiqueta});

  final String estado;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (Color fondo, Color texto) = switch (estado) {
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
        etiqueta,
        style: TextStyle(
          color: texto,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _RechazarLicenciaDialog extends StatefulWidget {
  const _RechazarLicenciaDialog({required this.choferNombre});

  final String choferNombre;

  @override
  State<_RechazarLicenciaDialog> createState() =>
      _RechazarLicenciaDialogState();
}

class _RechazarLicenciaDialogState extends State<_RechazarLicenciaDialog> {
  final TextEditingController _respuesta = TextEditingController();

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Rechazar solicitud'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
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

class _RechazarReactivacionDialog extends StatefulWidget {
  const _RechazarReactivacionDialog({required this.choferNombre});

  final String choferNombre;

  @override
  State<_RechazarReactivacionDialog> createState() =>
      _RechazarReactivacionDialogState();
}

class _RechazarReactivacionDialogState
    extends State<_RechazarReactivacionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Rechazar reactivación'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'La cuenta de ${widget.choferNombre} seguirá desactivada y no '
                'podrá enviar otra solicitud en este ciclo. Indica el motivo '
                'del rechazo:',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _motivo,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Motivo del rechazo',
                  hintText: 'Ej. Falta presentar el alta médica en oficina',
                ),
                validator: (String? v) {
                  final texto = v?.trim() ?? '';
                  if (texto.isEmpty) {
                    return 'Indica el motivo del rechazo';
                  }
                  if (texto.length < 5) {
                    return 'Escribe al menos 5 caracteres';
                  }
                  return null;
                },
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
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_motivo.text.trim());
            }
          },
          child: const Text('Rechazar solicitud'),
        ),
      ],
    );
  }
}

class _TarjetaSolicitudPunto extends StatelessWidget {
  const _TarjetaSolicitudPunto({
    required this.solicitud,
    required this.ocupada,
    required this.onAprobar,
    required this.onRechazar,
  });

  final SolicitudPunto solicitud;
  final bool ocupada;
  final VoidCallback onAprobar;
  final VoidCallback onRechazar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final s = solicitud;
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
              Icon(
                s.tipoPunto == TipoPunto.condominio
                    ? Icons.apartment_rounded
                    : Icons.add_location_alt_rounded,
                color: scheme.primary,
                size: 20,
              ),
              Text(
                s.nombre,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              _EstadoBadge(estado: s.estado, etiqueta: s.etiquetaEstado),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            <String>[
              s.tipoPunto.etiqueta,
              if (s.choferNombre != null) 'Propuesto por ${s.choferNombre}',
              if (s.createdAt != null) fechaHoraLocal(s.createdAt!),
            ].join(' · '),
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            'Dirección: ${s.direccion}',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Coordenadas: '
            '${coordenada(s.posicion.latitud, s.posicion.longitud)}',
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          if (s.observacion != null && s.observacion!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Observación: ${s.observacion}',
              style: const TextStyle(fontSize: 14),
            ),
          ],
          if (s.motivoRechazo != null &&
              s.motivoRechazo!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              'Motivo del rechazo: ${s.motivoRechazo}',
              style: TextStyle(fontSize: 14, color: scheme.error),
            ),
          ],
          if (s.resueltaEn != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Resuelta el ${fechaHoraLocal(s.resueltaEn!)}'
              '${s.resueltaPor != null ? ' por ${s.resueltaPor!.nombre}' : ''}',
              style: TextStyle(
                fontSize: 14,
                color: s.esAprobada ? eco.exito : scheme.onSurfaceVariant,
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
                  onPressed: ocupada ? null : onAprobar,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Aceptar'),
                ),
                OutlinedButton.icon(
                  onPressed: ocupada ? null : onRechazar,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Rechazar'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RechazarSolicitudPuntoDialog extends StatefulWidget {
  const _RechazarSolicitudPuntoDialog({required this.nombrePunto});

  final String nombrePunto;

  @override
  State<_RechazarSolicitudPuntoDialog> createState() =>
      _RechazarSolicitudPuntoDialogState();
}

class _RechazarSolicitudPuntoDialogState
    extends State<_RechazarSolicitudPuntoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Rechazar propuesta de punto'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Indica el motivo del rechazo para «${widget.nombrePunto}». '
                'El chofer recibirá esta notificación.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _motivo,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Motivo del rechazo',
                  hintText: 'Ej. Ubicación duplicada o sin acceso para camión',
                ),
                validator: (String? v) {
                  final texto = v?.trim() ?? '';
                  if (texto.isEmpty) {
                    return 'Indica el motivo del rechazo';
                  }
                  if (texto.length < 5) {
                    return 'Escribe al menos 5 caracteres';
                  }
                  return null;
                },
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
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_motivo.text.trim());
            }
          },
          child: const Text('Rechazar propuesta'),
        ),
      ],
    );
  }
}
