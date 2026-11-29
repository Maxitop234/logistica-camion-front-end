import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../application/aviso_version.dart';
import '../domain/version_publicada.dart';

/// Si hay una versión nueva, la ofrece. La descarga se abre en el navegador:
/// la app no instala nada por sí misma.
Future<void> avisarVersionNueva(BuildContext context, WidgetRef ref) async {
  final abrir = ref.read(abrirEnlaceExternoProvider);
  final nueva = await ref.read(buscarVersionNuevaProvider)();
  if (nueva == null || !context.mounted) {
    return;
  }
  await ofrecerVersion(context, nueva, abrir);
}

/// Diálogo que ofrece descargar [nueva], con sus notas.
Future<void> ofrecerVersion(
  BuildContext context,
  VersionPublicada nueva,
  Future<bool> Function(Uri) abrir,
) async {
  final descargar = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text('Hay una versión nueva (${nueva.version})'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('Descarga el instalador y ábrelo para actualizar la app.'),
          if (nueva.notas.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(nueva.notas),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Más tarde'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Descargar'),
        ),
      ],
    ),
  );
  if (descargar ?? false) {
    try {
      await abrir(nueva.enlaceApk);
    } on Exception {
      // Sin navegador disponible no hay nada más que hacer.
    }
  }
}
