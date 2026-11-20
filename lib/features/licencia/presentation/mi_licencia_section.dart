import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_pdf_viewer.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/licencia_notifiers.dart';
import '../data/licencia_repository.dart';
import '../domain/licencia_chofer.dart';
import 'licencia_estado_badge.dart';

/// Límite de tamaño permitido por el servidor (5 MB).
const int _tamanoMaximoPdfBytes = 5 * 1024 * 1024;

/// Sección "Mi licencia" del portal chofer: carga con vista previa obligatoria,
/// doble confirmación, bloqueo y solicitud de habilitación de borrado.
class MiLicenciaSection extends ConsumerStatefulWidget {
  const MiLicenciaSection({super.key});

  @override
  ConsumerState<MiLicenciaSection> createState() => _MiLicenciaSectionState();
}

class _MiLicenciaSectionState extends ConsumerState<MiLicenciaSection> {
  PdfSeleccionado? _borrador;
  String? _errorLocal;
  bool _ocupado = false;

  bool _esPdfValido(Uint8List bytes) =>
      bytes.length >= 5 &&
      bytes[0] == 0x25 && // %
      bytes[1] == 0x50 && // P
      bytes[2] == 0x44 && // D
      bytes[3] == 0x46 && // F
      bytes[4] == 0x2D; // -

  Future<void> _seleccionarPdf() async {
    setState(() => _errorLocal = null);
    final seleccionado = await ref.read(seleccionarPdfProvider)();
    if (seleccionado == null || !mounted) {
      return;
    }
    if (!seleccionado.nombre.toLowerCase().endsWith('.pdf') ||
        !_esPdfValido(seleccionado.bytes)) {
      setState(() {
        _borrador = null;
        _errorLocal =
            'El archivo elegido no es un documento PDF válido. '
            'Descarga tu Hoja de Vida del Conductor en formato PDF.';
      });
      return;
    }
    if (seleccionado.bytes.length > _tamanoMaximoPdfBytes) {
      setState(() {
        _borrador = null;
        _errorLocal = 'El PDF supera el tamaño máximo permitido (5 MB).';
      });
      return;
    }
    setState(() => _borrador = seleccionado);
  }

  Future<void> _subirConDobleConfirmacion() async {
    final pdf = _borrador;
    if (pdf == null) {
      return;
    }

    // Paso 1: confirmación con casilla explícita de revisión y bloqueo.
    final paso1 = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) =>
          _Paso1ConfirmacionDialog(nombreArchivo: pdf.nombre),
    );
    if (paso1 != true || !mounted) {
      return;
    }

    // Paso 2: segunda confirmación definitiva antes de enviar al servidor.
    final paso2 = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Confirmación final'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            '¿Confirmas la subida definitiva de «${pdf.nombre}»?\n\n'
            'Una vez cargado, el archivo quedará bloqueado y no podrás borrarlo '
            'ni reemplazarlo sin autorización del administrador.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar subida definitiva'),
          ),
        ],
      ),
    );
    if (paso2 != true || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _ocupado = true;
      _errorLocal = null;
    });
    try {
      await ref
          .read(licenciaChoferProvider.notifier)
          .subir(nombre: pdf.nombre, bytes: pdf.bytes);
      if (mounted) {
        setState(() {
          _borrador = null;
          _ocupado = false;
        });
        showEcoSnackBar(
          messenger,
          'Documento subido. Tu licencia quedó en revisión.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorLocal = e.message;
          _ocupado = false;
        });
      }
    }
  }

  Future<void> _verMiDocumento(LicenciaChofer licencia) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _ocupado = true);
    try {
      final archivo = await ref
          .read(licenciaRepositoryProvider)
          .descargarMiPdf();
      if (!mounted) {
        return;
      }
      setState(() => _ocupado = false);
      await showEcoDialog<void>(
        context: context,
        builder: (BuildContext ctx) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                  child: Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Mi Hoja de Vida del Conductor',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: EcoPdfViewer(
                      bytes: Uint8List.fromList(archivo.bytes),
                      nombre:
                          archivo.nombre ??
                          licencia.archivoNombre ??
                          'hoja_vida_conductor.pdf',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _ocupado = false);
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    }
  }

  Future<void> _manejarEliminar(LicenciaChofer licencia) async {
    if (licencia.borradoHabilitado) {
      await _confirmarEliminacionHabilitada();
      return;
    }

    if (licencia.tieneSolicitudPendiente) {
      await showEcoDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          actionsAlignment: MainAxisAlignment.center,
          actionsOverflowAlignment: OverflowBarAlignment.center,
          title: const Text('Solicitud ya enviada'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: const Text(
              'El borrado está deshabilitado por seguridad y ya tienes una '
              'solicitud pendiente de revisión por el administrador. '
              'Espera su respuesta antes de enviar otra.',
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return;
    }

    final quiereSolicitar = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Borrado deshabilitado por seguridad'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: const Text(
            'Una vez subida tu Hoja de Vida del Conductor no puedes eliminarla '
            'por tu cuenta.\n\n'
            '¿Deseas enviar una solicitud al administrador para que habilite el '
            'borrado de este documento?',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Enviar solicitud'),
          ),
        ],
      ),
    );
    if (quiereSolicitar != true || !mounted) {
      return;
    }

    final motivo = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) => const _MotivoSolicitudBorradoDialog(),
    );
    if (motivo == null || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _ocupado = true;
      _errorLocal = null;
    });
    try {
      await ref.read(licenciaChoferProvider.notifier).solicitarBorrado(motivo);
      if (mounted) {
        setState(() => _ocupado = false);
        showEcoSnackBar(
          messenger,
          'Solicitud enviada al administrador. Te avisaremos aquí cuando responda.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorLocal = e.message;
          _ocupado = false;
        });
      }
    }
  }

  Future<void> _confirmarEliminacionHabilitada() async {
    final ok = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Eliminar documento'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: const Text(
            'El administrador habilitó el borrado de tu PDF. '
            '¿Deseas eliminarlo ahora para volver a subir tu Hoja de Vida del Conductor?',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar ahora'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _ocupado = true;
      _errorLocal = null;
    });
    try {
      await ref.read(licenciaChoferProvider.notifier).eliminar();
      if (mounted) {
        setState(() => _ocupado = false);
        showEcoSnackBar(
          messenger,
          'Documento eliminado. Ya puedes subir el PDF correcto.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorLocal = e.message;
          _ocupado = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final licenciaAsync = ref.watch(licenciaChoferProvider);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return licenciaAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (Object e, StackTrace _) => Padding(
        padding: const EdgeInsets.all(24),
        child: ErrorRetry(
          message: e is ApiException
              ? e.message
              : 'No se pudo cargar el estado de tu licencia.',
          onRetry: () => ref.invalidate(licenciaChoferProvider),
        ),
      ),
      data: (LicenciaChofer licencia) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const EcoHeroBanner(
            icon: Icons.verified_user_rounded,
            title: 'Verificación de licencia',
            subtitle:
                'Sube tu Hoja de Vida del Conductor en PDF (descargada desde '
                'el Registro Civil con ClaveÚnica) para validación administrativa.',
          ),
          const SizedBox(height: 16),
          EcoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'Estado actual',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    LicenciaEstadoBadge(licencia: licencia),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  licencia.esVerificada
                      ? 'Tu licencia fue verificada por administración.'
                      : licencia.esRechazada
                      ? 'Tu documento anterior fue rechazado por administración. '
                            'Revisa el motivo y sube nuevamente tu Hoja de Vida del Conductor en PDF.'
                      : licencia.tieneArchivo
                      ? 'Tu PDF fue recibido y está en revisión. Por seguridad no '
                            'puedes reemplazarlo ni borrarlo sin autorización del administrador.'
                      : 'Aún no has subido tu Hoja de Vida del Conductor. '
                            'Selecciona el PDF y revísalo en la vista previa antes de subirlo.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (licencia.esRechazada) ...<Widget>[
                  const SizedBox(height: 12),
                  _BannerAviso(
                    icono: Icons.gpp_bad,
                    fondo: scheme.errorContainer,
                    texto: scheme.onErrorContainer,
                    mensaje:
                        'Motivo del rechazo: '
                        '${licencia.motivoRechazo ?? 'Documento rechazado por administración.'}'
                        '${licencia.rechazadaEn != null ? ' (${fechaHoraLocal(licencia.rechazadaEn!)})' : ''}',
                  ),
                ],
                if (licencia.subidaEn != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    'Archivo: ${licencia.archivoNombre ?? 'hoja_vida_conductor.pdf'} · '
                    'subido el ${fechaHoraLocal(licencia.subidaEn!)}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
                      fontWeight: FontWeight.w700,
                      color: eco.exito,
                    ),
                  ),
                ],
                if (licencia.tieneArchivo &&
                    licencia.borradoHabilitado) ...<Widget>[
                  const SizedBox(height: 12),
                  _BannerAviso(
                    icono: Icons.lock_open_rounded,
                    fondo: eco.exitoContenedor,
                    texto: eco.onExitoContenedor,
                    mensaje:
                        'El administrador habilitó el borrado de tu documento. '
                        'Pulsa «Eliminar documento» para quitarlo y subir el PDF correcto.',
                  ),
                ] else if (licencia.tieneArchivo &&
                    licencia.ultimaSolicitud != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _AvisoUltimaSolicitud(solicitud: licencia.ultimaSolicitud!),
                ],
                if (licencia.tieneArchivo) ...<Widget>[
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _ocupado
                            ? null
                            : () => _verMiDocumento(licencia),
                        icon: const Icon(Icons.picture_as_pdf_rounded),
                        label: const Text('Ver mi documento'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _ocupado
                            ? null
                            : () => _manejarEliminar(licencia),
                        icon: Icon(
                          licencia.borradoHabilitado
                              ? Icons.delete_outline_rounded
                              : Icons.lock_outline_rounded,
                        ),
                        label: const Text('Eliminar documento'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (licencia.puedeSubir) ...<Widget>[
            const SizedBox(height: 16),
            EcoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Subir Hoja de Vida del Conductor (PDF)',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Solo se aceptan archivos PDF de hasta 5 MB. Deberás '
                    'revisar la vista previa antes de confirmar la subida.',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: _ocupado ? null : _seleccionarPdf,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(
                          _borrador == null
                              ? 'Seleccionar PDF'
                              : 'Cambiar archivo',
                        ),
                      ),
                      if (_borrador != null)
                        FilledButton.icon(
                          onPressed: _ocupado
                              ? null
                              : _subirConDobleConfirmacion,
                          icon: const Icon(Icons.cloud_upload_rounded),
                          label: const Text('Subir documento'),
                        ),
                    ],
                  ),
                  if (_errorLocal != null) ...<Widget>[
                    const SizedBox(height: 12),
                    Text(
                      _errorLocal!,
                      style: TextStyle(fontSize: 14, color: scheme.error),
                    ),
                  ],
                  if (_borrador != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Text(
                      'Vista previa obligatoria antes de subir',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    EcoPdfViewer(
                      bytes: _borrador!.bytes,
                      nombre: _borrador!.nombre,
                    ),
                  ],
                ],
              ),
            ),
          ] else if (_errorLocal != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              _errorLocal!,
              style: TextStyle(fontSize: 14, color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvisoUltimaSolicitud extends StatelessWidget {
  const _AvisoUltimaSolicitud({required this.solicitud});

  final SolicitudBorradoLicencia solicitud;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    if (solicitud.esPendiente) {
      return _BannerAviso(
        icono: Icons.hourglass_top_rounded,
        fondo: eco.pendienteContenedor,
        texto: eco.onPendienteContenedor,
        mensaje:
            'Solicitud de borrado pendiente de revisión por el administrador. '
            'Motivo enviado: «${solicitud.motivo}».',
      );
    }
    if (solicitud.esRechazada) {
      final extra =
          solicitud.respuestaAdmin != null &&
              solicitud.respuestaAdmin!.isNotEmpty
          ? ' Observación: «${solicitud.respuestaAdmin}».'
          : '';
      return _BannerAviso(
        icono: Icons.info_outline_rounded,
        fondo: scheme.errorContainer,
        texto: scheme.onErrorContainer,
        mensaje:
            'Tu última solicitud de borrado fue rechazada por el administrador.$extra',
      );
    }
    return const SizedBox.shrink();
  }
}

class _BannerAviso extends StatelessWidget {
  const _BannerAviso({
    required this.icono,
    required this.fondo,
    required this.texto,
    required this.mensaje,
  });

  final IconData icono;
  final Color fondo;
  final Color texto;
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icono, color: texto),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensaje,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Paso1ConfirmacionDialog extends StatefulWidget {
  const _Paso1ConfirmacionDialog({required this.nombreArchivo});

  final String nombreArchivo;

  @override
  State<_Paso1ConfirmacionDialog> createState() =>
      _Paso1ConfirmacionDialogState();
}

class _Paso1ConfirmacionDialogState extends State<_Paso1ConfirmacionDialog> {
  bool _acepto = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Revisar antes de subir'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Vas a subir el archivo «${widget.nombreArchivo}» como tu Hoja '
                'de Vida del Conductor.',
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _acepto,
                onChanged: (bool? v) => setState(() => _acepto = v ?? false),
                title: const Text(
                  'Revisé la vista previa y entiendo que una vez subido no '
                  'podré borrarlo ni reemplazarlo por mi cuenta.',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _acepto ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Continuar'),
        ),
      ],
    );
  }
}

class _MotivoSolicitudBorradoDialog extends StatefulWidget {
  const _MotivoSolicitudBorradoDialog();

  @override
  State<_MotivoSolicitudBorradoDialog> createState() =>
      _MotivoSolicitudBorradoDialogState();
}

class _MotivoSolicitudBorradoDialogState
    extends State<_MotivoSolicitudBorradoDialog> {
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
      title: const Text('Solicitar habilitación de borrado'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Explica al administrador por qué necesitas eliminar el PDF actual:',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _motivo,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Motivo de la solicitud',
                  hintText: 'Ej. Subí un archivo equivocado',
                ),
                validator: (String? v) {
                  final texto = v?.trim() ?? '';
                  if (texto.isEmpty) {
                    return 'Indica el motivo de la solicitud';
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
          child: const Text('Enviar al administrador'),
        ),
      ],
    );
  }
}
