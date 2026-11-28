import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/export/guardar_archivo.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_pdf_viewer.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../licencia/application/licencia_notifiers.dart';
import '../../licencia/data/licencia_repository.dart';
import '../../licencia/domain/licencia_chofer.dart';
import '../../licencia/presentation/licencia_estado_badge.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';

/// Abre el diálogo administrativo para revisar, verificar o destrabar la
/// Hoja de Vida del Conductor de [chofer].
Future<void> showChoferLicenciaDialog(BuildContext context, Chofer chofer) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _ChoferLicenciaDialog(chofer: chofer),
    );

class _ChoferLicenciaDialog extends ConsumerStatefulWidget {
  const _ChoferLicenciaDialog({required this.chofer});

  final Chofer chofer;

  @override
  ConsumerState<_ChoferLicenciaDialog> createState() =>
      _ChoferLicenciaDialogState();
}

class _ChoferLicenciaDialogState extends ConsumerState<_ChoferLicenciaDialog> {
  Uint8List? _pdfBytes;
  String? _pdfNombre;
  bool _cargandoPdf = false;
  String? _errorPdf;
  bool _procesando = false;
  String? _errorAccion;

  @override
  void initState() {
    super.initState();
    if (widget.chofer.licencia.tieneArchivo) {
      _cargarPdf();
    }
  }

  Future<void> _cargarPdf() async {
    setState(() {
      _cargandoPdf = true;
      _errorPdf = null;
    });
    try {
      final archivo = await ref
          .read(licenciaRepositoryProvider)
          .descargarPdfChofer(widget.chofer.id);
      if (mounted) {
        setState(() {
          _pdfBytes = Uint8List.fromList(archivo.bytes);
          _pdfNombre =
              archivo.nombre ??
              widget.chofer.licencia.archivoNombre ??
              'hoja_vida_conductor.pdf';
          _cargandoPdf = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorPdf = e.message;
          _cargandoPdf = false;
        });
      }
    }
  }

  Future<void> _descargar() async {
    final bytes = _pdfBytes;
    if (bytes == null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final nombre = _pdfNombre ?? 'hoja_vida_${widget.chofer.id}.pdf';
    final destino = await ref.read(guardarArchivoProvider)(
      nombre,
      bytes,
      'application/pdf',
    );
    showEcoSnackBar(messenger, destino, zoom: zoom);
  }

  Future<void> _verificar(Chofer chofer) async {
    final clase = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) => _DialogoVerificar(chofer: chofer),
    );
    if (clase == null || !mounted) {
      return;
    }
    await _ejecutarAccion(
      () => ref
          .read(licenciaRepositoryProvider)
          .verificarChofer(chofer.id, licenciaClase: clase),
      'Licencia de ${chofer.nombre} marcada como verificada.',
    );
  }

  Future<void> _desverificar(Chofer chofer) async {
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Quitar verificación'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            '¿Quitar la verificación de la licencia de ${chofer.nombre}? '
            'El estado volverá a «En revisión» conservando el archivo '
            'actual para revisión posterior. Esta acción queda registrada en '
            'auditoría.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Quitar verificación'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) {
      return;
    }
    await _ejecutarAccion(
      () => ref.read(licenciaRepositoryProvider).desverificarChofer(chofer.id),
      'Verificación removida. El PDF de ${chofer.nombre} quedó en revisión.',
    );
  }

  Future<void> _rechazar(Chofer chofer) async {
    final motivo = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) =>
          _MotivoRechazoLicenciaDialog(nombreChofer: chofer.nombre),
    );
    if (motivo == null || !mounted) {
      return;
    }
    await _ejecutarAccion(
      () => ref
          .read(licenciaRepositoryProvider)
          .rechazarChofer(chofer.id, motivo: motivo),
      'Licencia de ${chofer.nombre} rechazada. Podrá subir un nuevo PDF.',
    );
  }

  Future<void> _destrabar(Chofer chofer) async {
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Destrabar licencia'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            'Se eliminará el PDF actual de ${chofer.nombre} y el estado volverá '
            'a «Sin PDF» para que pueda subir un documento nuevo. '
            'Esta acción queda registrada en auditoría.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Destrabar y eliminar PDF'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) {
      return;
    }
    await _ejecutarAccion(
      () => ref.read(licenciaRepositoryProvider).destrabarChofer(chofer.id),
      'Licencia destrabada. ${chofer.nombre} ya puede subir un nuevo PDF.',
    );
  }

  Future<void> _ejecutarAccion(
    Future<void> Function() accion,
    String mensajeExito,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _procesando = true;
      _errorAccion = null;
    });
    try {
      await accion();
      ref.invalidate(choferesProvider);
      ref.invalidate(notificacionesLicenciaProvider);
      if (mounted) {
        Navigator.of(context).pop();
        showEcoSnackBar(messenger, mensajeExito, zoom: zoom);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorAccion = e.message;
          _procesando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final chofer = widget.chofer;
    final licencia = chofer.licencia;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 12, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Licencia · ${chofer.nombre}',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${chofer.email} · Clase ${chofer.claseEtiqueta}',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        LicenciaEstadoBadge(licencia: licencia),
                        if (licencia.borradoHabilitado)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: eco.pendienteContenedor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Borrado habilitado para el chofer',
                              style: TextStyle(
                                color: eco.onPendienteContenedor,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (licencia.subidaEn != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        'Subido el ${fechaHoraLocal(licencia.subidaEn!)}'
                        '${licencia.archivoNombre != null ? ' · ${licencia.archivoNombre}' : ''}',
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (licencia.esVerificada &&
                        licencia.verificadaEn != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'Verificada el ${fechaHoraLocal(licencia.verificadaEn!)}'
                        '${licencia.verificadaPor != null ? ' por ${licencia.verificadaPor!.nombre}' : ''}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: eco.exito,
                        ),
                      ),
                    ],
                    if (licencia.esRechazada) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.errorContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(Icons.gpp_bad, color: scheme.onErrorContainer),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Licencia rechazada',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onErrorContainer,
                                    ),
                                  ),
                                  if (licencia.motivoRechazo != null &&
                                      licencia
                                          .motivoRechazo!
                                          .isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Motivo: ${licencia.motivoRechazo}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ],
                                  if (licencia.rechazadaEn != null ||
                                      licencia.rechazadaPor !=
                                          null) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Rechazada'
                                      '${licencia.rechazadaEn != null ? ' el ${fechaHoraLocal(licencia.rechazadaEn!)}' : ''}'
                                      '${licencia.rechazadaPor != null ? ' por ${licencia.rechazadaPor!.nombre}' : ''}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (!licencia.tieneArchivo)
                      EcoCard(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          licencia.esRechazada
                              ? 'El documento anterior fue eliminado tras el '
                                    'rechazo. El chofer ya puede subir un nuevo PDF.'
                              : 'Este chofer aún no ha subido su Hoja de Vida '
                                    'del Conductor en PDF.',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else if (_cargandoPdf)
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_errorPdf != null)
                      EcoCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _errorPdf!,
                              style: TextStyle(
                                fontSize: 14,
                                color: scheme.error,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _cargarPdf,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (_pdfBytes != null)
                      EcoPdfViewer(
                        bytes: _pdfBytes!,
                        nombre: _pdfNombre ?? 'hoja_vida_conductor.pdf',
                        alto: 340,
                      ),
                    if (_errorAccion != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        _errorAccion!,
                        style: TextStyle(fontSize: 14, color: scheme.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: <Widget>[
                        if (licencia.esEnRevision) ...<Widget>[
                          FilledButton.icon(
                            onPressed: _procesando
                                ? null
                                : () => _verificar(chofer),
                            icon: const Icon(Icons.verified),
                            label: const Text('Marcar como verificada'),
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: scheme.errorContainer,
                              foregroundColor: scheme.onErrorContainer,
                            ),
                            onPressed: _procesando
                                ? null
                                : () => _rechazar(chofer),
                            icon: const Icon(Icons.gpp_bad),
                            label: const Text('Rechazar'),
                          ),
                        ],
                        if (licencia.esVerificada)
                          OutlinedButton.icon(
                            onPressed: _procesando
                                ? null
                                : () => _desverificar(chofer),
                            icon: const Icon(Icons.remove_moderator_outlined),
                            label: const Text('Quitar verificación'),
                          ),
                        if (_pdfBytes != null)
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _descargar,
                            icon: const Icon(Icons.download_rounded),
                            label: const Text('Descargar PDF'),
                          ),
                        if (licencia.tieneArchivo || licencia.esVerificada)
                          OutlinedButton.icon(
                            onPressed: _procesando
                                ? null
                                : () => _destrabar(chofer),
                            icon: const Icon(Icons.lock_open_rounded),
                            label: const Text('Destrabar licencia'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MotivoRechazoLicenciaDialog extends StatefulWidget {
  const _MotivoRechazoLicenciaDialog({required this.nombreChofer});

  final String nombreChofer;

  @override
  State<_MotivoRechazoLicenciaDialog> createState() =>
      _MotivoRechazoLicenciaDialogState();
}

class _MotivoRechazoLicenciaDialogState
    extends State<_MotivoRechazoLicenciaDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Rechazar licencia'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Se eliminará el PDF actual de ${widget.nombreChofer} y '
                  'quedará en estado «Rechazada» para que pueda subir uno '
                  'nuevo. Indica el motivo del rechazo:',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _motivo,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Motivo del rechazo',
                    hintText:
                        'Ej. El documento no es la Hoja de Vida del Conductor',
                    hintMaxLines: 2,
                    errorMaxLines: 3,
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
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_motivo.text.trim());
            }
          },
          child: const Text('Confirmar rechazo'),
        ),
      ],
    );
  }
}

/// Confirmación de la verificación: la clase de licencia es obligatoria.
class _DialogoVerificar extends StatefulWidget {
  const _DialogoVerificar({required this.chofer});

  final Chofer chofer;

  @override
  State<_DialogoVerificar> createState() => _DialogoVerificarState();
}

class _DialogoVerificarState extends State<_DialogoVerificar> {
  late String? _clase = widget.chofer.licenciaClase;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Confirmar verificación'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: <Widget>[
              Text(
                '¿Confirmas que validaste la Hoja de Vida del Conductor de '
                '${widget.chofer.nombre} y deseas marcar su licencia como '
                'verificada?',
              ),
              EcoSelectField<String?>(
                label: 'Clase de licencia (obligatoria)',
                value: _clase,
                options: <String?, String>{
                  null: 'Elige una clase',
                  for (final String c in licenciaClases) c: c,
                },
                onChanged: (String? v) => setState(() => _clase = v),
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
          onPressed: _clase == null
              ? null
              : () => Navigator.of(context).pop(_clase),
          child: const Text('Marcar verificada'),
        ),
      ],
    );
  }
}
