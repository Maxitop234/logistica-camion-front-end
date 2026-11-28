import 'package:flutter/material.dart';

import '../../../core/zoom/eco_overlays.dart';

/// Pide confirmación antes de cerrar la sesión; `true` si la persona acepta.
Future<bool> confirmarCierreDeSesion(BuildContext context) async {
  final confirmado = await showEcoDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Cerrar sesión'),
      content: const Text('¿Seguro que quieres cerrar sesión?'),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Volver'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );
  return confirmado ?? false;
}
