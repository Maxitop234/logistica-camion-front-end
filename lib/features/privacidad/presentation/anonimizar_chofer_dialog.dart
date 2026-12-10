import 'package:flutter/material.dart';

import '../../../core/zoom/eco_overlays.dart';

/// Motivos que acepta `POST /choferes/{id}/anonimizar` (códigos, no texto libre).
const Map<String, String> motivosAnonimizacion = <String, String>{
  'solicitud_titular': 'Lo pidió el chofer (derecho de supresión)',
  'fin_relacion_laboral': 'Terminó la relación laboral',
  'otro': 'Otro motivo',
};

/// Pide el motivo y la confirmación escrita; devuelve el código del motivo o
/// `null` si se cancela. La anonimización no se puede deshacer.
Future<String?> pedirConfirmacionAnonimizar(
  BuildContext context, {
  required String nombreChofer,
}) => showEcoDialog<String>(
  context: context,
  builder: (BuildContext ctx) =>
      _AnonimizarChoferDialog(nombreChofer: nombreChofer),
);

class _AnonimizarChoferDialog extends StatefulWidget {
  const _AnonimizarChoferDialog({required this.nombreChofer});

  final String nombreChofer;

  @override
  State<_AnonimizarChoferDialog> createState() =>
      _AnonimizarChoferDialogState();
}

class _AnonimizarChoferDialogState extends State<_AnonimizarChoferDialog> {
  String _motivo = 'solicitud_titular';
  final TextEditingController _confirmacion = TextEditingController();

  @override
  void dispose() {
    _confirmacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final confirmado = _confirmacion.text.trim() == 'ANONIMIZAR';
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Anonimizar datos del chofer'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: <Widget>[
              Text(
                'Se borrarán el nombre, teléfono, RUT, correo, licencia, traza '
                'GPS y notificaciones de ${widget.nombreChofer}. Sus rutas y '
                'cargas quedan para los indicadores, sin asociarse a una '
                'persona. Esta acción no se puede deshacer.',
                style: TextStyle(fontSize: 14, color: scheme.error),
              ),
              DropdownButtonFormField<String>(
                initialValue: _motivo,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Motivo'),
                items: <DropdownMenuItem<String>>[
                  for (final MapEntry<String, String> m
                      in motivosAnonimizacion.entries)
                    DropdownMenuItem<String>(
                      value: m.key,
                      child: Text(m.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (String? v) =>
                    setState(() => _motivo = v ?? _motivo),
              ),
              TextField(
                controller: _confirmacion,
                decoration: const InputDecoration(
                  labelText: 'Escribe ANONIMIZAR para confirmar',
                ),
                onChanged: (_) => setState(() {}),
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
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: confirmado
              ? () => Navigator.of(context).pop(_motivo)
              : null,
          child: const Text('Anonimizar'),
        ),
      ],
    );
  }
}
