import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../zoom/eco_overlays.dart';

/// Muestra un dato sensible (contraseña temporal o códigos de recuperación)
/// una sola vez, con botón para copiarlo. Al cerrar no se puede volver a ver.
Future<void> mostrarSecretoUnaVez(
  BuildContext context, {
  required String titulo,
  required String explicacion,
  required String secreto,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) => _SecretoUnaVezDialog(
    titulo: titulo,
    explicacion: explicacion,
    secreto: secreto,
  ),
);

class _SecretoUnaVezDialog extends StatefulWidget {
  const _SecretoUnaVezDialog({
    required this.titulo,
    required this.explicacion,
    required this.secreto,
  });

  final String titulo;
  final String explicacion;
  final String secreto;

  @override
  State<_SecretoUnaVezDialog> createState() => _SecretoUnaVezDialogState();
}

class _SecretoUnaVezDialogState extends State<_SecretoUnaVezDialog> {
  bool _copiado = false;

  Future<void> _copiar() async {
    await Clipboard.setData(ClipboardData(text: widget.secreto));
    if (mounted) {
      setState(() => _copiado = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: <Widget>[
            Text(widget.explicacion),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                widget.secreto,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              'Se muestra una sola vez: cópiala antes de cerrar.',
              style: TextStyle(
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton.icon(
          onPressed: _copiar,
          icon: Icon(_copiado ? Icons.check : Icons.copy),
          label: Text(_copiado ? 'Copiada' : 'Copiar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Listo'),
        ),
      ],
    );
  }
}
