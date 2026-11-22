import 'package:flutter/material.dart';

import '../zoom/eco_overlays.dart';

/// Largo mínimo del motivo (evita respuestas como "x").
const int motivoMinimo = 5;

/// Pide confirmación para desactivar algo junto con un motivo obligatorio.
/// Devuelve el motivo escrito (sin espacios sobrantes) o null si se canceló.
Future<String?> pedirMotivoDesactivacion(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String textoConfirmar = 'Desactivar',
  String textoVacio = 'Indica el motivo de la desactivación',
}) {
  return showEcoDialog<String>(
    context: context,
    builder: (BuildContext ctx) => _MotivoDialog(
      titulo: titulo,
      mensaje: mensaje,
      textoConfirmar: textoConfirmar,
      textoVacio: textoVacio,
    ),
  );
}

class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog({
    required this.titulo,
    required this.mensaje,
    required this.textoConfirmar,
    required this.textoVacio,
  });

  final String titulo;
  final String mensaje;
  final String textoConfirmar;
  final String textoVacio;

  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _motivo = TextEditingController();

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_motivo.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(widget.titulo),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(widget.mensaje),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _motivo,
                  autofocus: true,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Motivo',
                    hintText: 'Ej.: falla mecánica, término de contrato',
                    hintMaxLines: 2,
                    errorMaxLines: 3,
                  ),
                  validator: (String? v) {
                    final texto = v?.trim() ?? '';
                    if (texto.isEmpty) {
                      return widget.textoVacio;
                    }
                    if (texto.length < motivoMinimo) {
                      return 'Escribe al menos $motivoMinimo caracteres';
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
        FilledButton(onPressed: _confirmar, child: Text(widget.textoConfirmar)),
      ],
    );
  }
}
