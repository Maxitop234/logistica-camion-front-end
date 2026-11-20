import 'package:flutter/material.dart';

import '../../../core/widgets/motivo_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';

/// Opción que despliega el campo de texto personalizado.
const String motivoDesactivacionOtro = 'Otro';

/// Motivos predeterminados para desactivar la cuenta de un chofer.
const List<String> motivosDesactivacionChofer = <String>[
  'Licencia médica',
  'Vacaciones o permiso',
  'Licencia de conducir vencida o suspendida',
  'Suspensión disciplinaria',
  'Término de contrato / despido',
  motivoDesactivacionOtro,
];

/// Abre el diálogo para desactivar al chofer con motivos predeterminados.
/// Solo cuando se elige «Otro» solicita escribir un motivo personalizado.
Future<String?> pedirMotivoDesactivacionChofer(
  BuildContext context, {
  required String nombreChofer,
}) {
  return showEcoDialog<String>(
    context: context,
    builder: (BuildContext ctx) =>
        _DesactivarChoferDialog(nombreChofer: nombreChofer),
  );
}

class _DesactivarChoferDialog extends StatefulWidget {
  const _DesactivarChoferDialog({required this.nombreChofer});

  final String nombreChofer;

  @override
  State<_DesactivarChoferDialog> createState() =>
      _DesactivarChoferDialogState();
}

class _DesactivarChoferDialogState extends State<_DesactivarChoferDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _otroMotivo = TextEditingController();
  String _seleccionado = motivosDesactivacionChofer.first;

  bool get _esOtro => _seleccionado == motivoDesactivacionOtro;

  @override
  void dispose() {
    _otroMotivo.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (_esOtro) {
      if (!_formKey.currentState!.validate()) {
        return;
      }
      Navigator.of(context).pop(_otroMotivo.text.trim());
      return;
    }
    Navigator.of(context).pop(_seleccionado);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Desactivar chofer'),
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
                  '¿Desactivar la cuenta de ${widget.nombreChofer}? '
                  'Perderá acceso a funciones operativas hasta que sea reactivada.',
                ),
                const SizedBox(height: 16),
                EcoSelectField<String>(
                  label: 'Motivo de desactivación',
                  value: _seleccionado,
                  options: <String, String>{
                    for (final String m in motivosDesactivacionChofer) m: m,
                  },
                  onChanged: (String v) => setState(() => _seleccionado = v),
                ),
                if (_esOtro) ...<Widget>[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _otroMotivo,
                    autofocus: true,
                    maxLines: 3,
                    minLines: 2,
                    maxLength: 255,
                    decoration: const InputDecoration(
                      labelText: 'Especifica el motivo',
                      hintText: 'Ej. Reasignación temporal fuera de flota',
                      hintMaxLines: 2,
                      errorMaxLines: 3,
                    ),
                    validator: (String? v) {
                      final texto = v?.trim() ?? '';
                      if (texto.isEmpty) {
                        return 'Indica el motivo de la desactivación';
                      }
                      if (texto.length < motivoMinimo) {
                        return 'Escribe al menos $motivoMinimo caracteres';
                      }
                      return null;
                    },
                  ),
                ],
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
        FilledButton(onPressed: _confirmar, child: const Text('Desactivar')),
      ],
    );
  }
}
