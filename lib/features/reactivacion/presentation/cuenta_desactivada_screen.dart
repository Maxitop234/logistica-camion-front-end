import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../driver/presentation/cola_offline_widgets.dart';
import '../../driver/presentation/notificaciones_chofer_dialog.dart';
import '../../licencia/domain/licencia_chofer.dart';
import '../../privacidad/presentation/aviso_privacidad_widgets.dart';
import '../application/reactivacion_notifiers.dart';
import '../domain/estado_cuenta_chofer.dart';

/// Pantalla restringida para choferes con `is_active = false`: sin pestañas ni
/// funciones operativas; muestra motivo de desactivación, estado de solicitud
/// de reactivación, botón para actualizar estado y cierre de sesión.
class CuentaDesactivadaScreen extends ConsumerStatefulWidget {
  const CuentaDesactivadaScreen({super.key});

  @override
  ConsumerState<CuentaDesactivadaScreen> createState() =>
      _CuentaDesactivadaScreenState();
}

class _CuentaDesactivadaScreenState
    extends ConsumerState<CuentaDesactivadaScreen> {
  bool _enviando = false;

  Future<void> _actualizarEstado() async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    try {
      await ref.read(estadoCuentaChoferProvider.notifier).actualizar();
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    }
  }

  Future<void> _solicitarReactivacion() async {
    final motivo = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) => const _SolicitarReactivacionDialog(),
    );
    if (motivo == null || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _enviando = true);
    try {
      await ref.read(estadoCuentaChoferProvider.notifier).solicitar(motivo);
      if (mounted) {
        showEcoSnackBar(
          messenger,
          'Solicitud de reactivación enviada al administrador.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estadoAsync = ref.watch(estadoCuentaChoferProvider);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Row(
          children: <Widget>[
            const EcoLogo(size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Cuenta desactivada',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          const NotificacionesChoferButton(),
          IconButton(
            tooltip: 'Actualizar estado',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _enviando ? null : _actualizarEstado,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => cerrarSesionChofer(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: estadoAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (Object e, StackTrace _) => ErrorRetry(
                  message: e is ApiException
                      ? e.message
                      : 'No se pudo consultar el estado de tu cuenta.',
                  onRetry: _actualizarEstado,
                ),
                data: (EstadoCuentaChofer estado) {
                  final solicitud = estado.solicitudReactivacion;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      EcoCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.block_rounded,
                                  color: scheme.error,
                                  size: 32,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        'Tu cuenta fue desactivada',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'El administrador desactivó tu acceso operativo a EcoRuta.',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: scheme.errorContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Motivo de la desactivación',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onErrorContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    estado.motivoDesactivacion ??
                                        'Desactivado por el administrador.',
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: scheme.onErrorContainer,
                                    ),
                                  ),
                                  if (estado.desactivadoEn != null) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Fecha: ${fechaHoraLocal(estado.desactivadoEn!)}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (solicitud == null &&
                                estado.puedeSolicitarReactivacion) ...<Widget>[
                              Text(
                                'Si consideras que ya puedes retomar tus funciones, '
                                'puedes enviar una solicitud al administrador.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _enviando
                                    ? null
                                    : _solicitarReactivacion,
                                icon: const Icon(Icons.send_rounded),
                                label: const Text('Solicitar reactivación'),
                              ),
                            ] else if (solicitud != null &&
                                solicitud.esPendiente) ...<Widget>[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: eco.pendienteContenedor,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Pendiente de revisión',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: eco.onPendienteContenedor,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tu solicitud ya fue enviada al administrador. '
                                      'Espera su respuesta antes de realizar otra acción.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: eco.onPendienteContenedor,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Motivo enviado: ${solicitud.motivo}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: eco.onPendienteContenedor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (solicitud != null &&
                                solicitud.esRechazada) ...<Widget>[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: scheme.errorContainer,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'Solicitud rechazada',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Motivo del rechazo: '
                                      '${solicitud.motivoRechazo ?? 'Sin detalle.'}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'No puedes enviar más solicitudes en este ciclo de '
                                      'desactivación. Contacta directamente a administración.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: <Widget>[
                                OutlinedButton.icon(
                                  onPressed: _enviando
                                      ? null
                                      : _actualizarEstado,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Actualizar estado'),
                                ),
                                const BotonDescargarMisDatos(),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      cerrarSesionChofer(context, ref),
                                  icon: const Icon(Icons.logout_rounded),
                                  label: const Text('Cerrar sesión'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SolicitarReactivacionDialog extends StatefulWidget {
  const _SolicitarReactivacionDialog();

  @override
  State<_SolicitarReactivacionDialog> createState() =>
      _SolicitarReactivacionDialogState();
}

class _SolicitarReactivacionDialogState
    extends State<_SolicitarReactivacionDialog> {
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
      title: const Text('Solicitar reactivación'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Indica al administrador el motivo por el cual solicitas '
                'reactivar tu cuenta:',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _motivo,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Motivo',
                  hintText: 'Ej. Ya tengo el alta médica',
                ),
                validator: (String? v) {
                  final texto = v?.trim() ?? '';
                  if (texto.isEmpty) {
                    return 'Indica el motivo de tu solicitud';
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
          child: const Text('Enviar solicitud'),
        ),
      ],
    );
  }
}
