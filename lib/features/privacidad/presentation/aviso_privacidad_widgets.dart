import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/export/guardar_archivo.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../data/privacidad_repository.dart';
import '../domain/aviso_privacidad.dart';

/// Contenido del aviso de privacidad: secciones con título y texto.
class AvisoPrivacidadContenido extends StatelessWidget {
  const AvisoPrivacidadContenido({required this.aviso, super.key});

  final AvisoPrivacidad aviso;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: <Widget>[
        for (final seccion in aviso.secciones)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: <Widget>[
              Text(
                seccion.titulo,
                style: textos.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(seccion.texto, style: const TextStyle(fontSize: 14)),
            ],
          ),
        Text(
          'Versión ${aviso.version}',
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Abre el aviso de privacidad vigente en un diálogo de solo lectura.
Future<void> showAvisoPrivacidadDialog(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => Consumer(
        builder: (BuildContext ctx, WidgetRef ref, Widget? _) {
          final aviso = ref.watch(avisoPrivacidadProvider);
          return AlertDialog(
            actionsAlignment: MainAxisAlignment.center,
            title: Text(aviso.value?.titulo ?? 'Aviso de privacidad'),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                child: aviso.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (Object e, StackTrace _) => ErrorRetry(
                    message: e is ApiException
                        ? e.message
                        : 'No se pudo cargar el aviso.',
                    onRetry: () => ref.invalidate(avisoPrivacidadProvider),
                  ),
                  data: (AvisoPrivacidad a) =>
                      AvisoPrivacidadContenido(aviso: a),
                ),
              ),
            ),
            actions: <Widget>[
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );

/// Descarga todos los datos del chofer en JSON (derechos de acceso y
/// portabilidad); funciona también con la cuenta desactivada.
class BotonDescargarMisDatos extends ConsumerStatefulWidget {
  const BotonDescargarMisDatos({super.key});

  @override
  ConsumerState<BotonDescargarMisDatos> createState() =>
      _BotonDescargarMisDatosState();
}

class _BotonDescargarMisDatosState
    extends ConsumerState<BotonDescargarMisDatos> {
  bool _descargando = false;

  Future<void> _descargar() async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _descargando = true);
    try {
      final archivo = await ref
          .read(privacidadRepositoryProvider)
          .descargarMisDatos();
      final destino = await ref.read(guardarArchivoProvider)(
        archivo.nombre ?? 'mis-datos-ecoruta.json',
        archivo.bytes,
        'application/json',
      );
      showEcoSnackBar(messenger, destino, zoom: zoom);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _descargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _descargando ? null : _descargar,
    icon: _descargando
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.download_rounded),
    label: const Text('Descargar mis datos'),
  );
}
