import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../application/aviso_version.dart';

/// Si hay una versión nueva, la ofrece. La descarga se abre en el navegador:
/// la app no instala nada por sí misma.
Future<void> avisarVersionNueva(BuildContext context, WidgetRef ref) async {
  final abrir = ref.read(abrirEnlaceExternoProvider);
  final nueva = await ref.read(buscarVersionNuevaProvider)();
  if (nueva == null || !context.mounted) {
    return;
  }
  final descargar = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text('Hay una versión nueva (${nueva.version})'),
      content: const Text(
        'Descarga el instalador y ábrelo para actualizar la app.',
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
