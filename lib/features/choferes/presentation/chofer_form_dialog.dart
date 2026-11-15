import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';

/// Abre el formulario para crear un chofer o editar [chofer].
Future<void> showChoferFormDialog(BuildContext context, {Chofer? chofer}) =>
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _ChoferFormDialog(chofer: chofer),
    );

/// Diálogo con el formulario del chofer: valida, guarda y muestra errores del API.
class _ChoferFormDialog extends ConsumerStatefulWidget {
  const _ChoferFormDialog({this.chofer});

  final Chofer? chofer;

  @override
  ConsumerState<_ChoferFormDialog> createState() => _ChoferFormDialogState();
}

class _ChoferFormDialogState extends ConsumerState<_ChoferFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _telefono;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _rut = TextEditingController();
  late String _licencia;
  late bool _disponible;
  bool _saving = false;
  String? _error;

  bool get _esEdicion => widget.chofer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.chofer;
    _nombre = TextEditingController(text: c?.nombre);
    _telefono = TextEditingController(text: c?.telefono);
    _licencia = c?.licenciaClase ?? 'A4';
    _disponible = c?.disponible ?? true;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _email.dispose();
    _password.dispose();
    _rut.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final telefono = _telefono.text.trim();
    final datos = <String, Object?>{
      'nombre': _nombre.text.trim(),
      'licencia_clase': _licencia,
      'telefono': telefono.isEmpty ? null : telefono,
      if (_esEdicion) 'disponible': _disponible,
      if (!_esEdicion) 'email': _email.text.trim(),
      if (!_esEdicion) 'password': _password.text,
      if (!_esEdicion) 'rut': _rut.text.trim(),
    };
    try {
      await ref
          .read(choferesProvider.notifier)
          .guardar(widget.chofer?.id, datos);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _saving = false;
        });
      }
    }
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_esEdicion ? 'Editar chofer' : 'Nuevo chofer'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              // Separación entre campos (los campos del tema van rellenos).
              spacing: 12,
              children: <Widget>[
                TextFormField(
                  controller: _nombre,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                  validator: _requerido,
                ),
                if (!_esEdicion) ...<Widget>[
                  TextFormField(
                    controller: _rut,
                    decoration: const InputDecoration(
                      labelText: 'RUT',
                      hintText: '12.345.678-5',
                    ),
                    validator: _requerido,
                  ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                    ),
                    validator: (String? v) => (v == null || !v.contains('@'))
                        ? 'Ingresa un correo válido'
                        : null,
                  ),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña (mínimo 8)',
                    ),
                    validator: (String? v) => (v == null || v.length < 8)
                        ? 'Mínimo 8 caracteres'
                        : null,
                  ),
                ],
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _licencia,
                  decoration: const InputDecoration(
                    labelText: 'Clase de licencia',
                  ),
                  items: <DropdownMenuItem<String>>[
                    for (final String c in licenciaClases)
                      DropdownMenuItem<String>(value: c, child: Text(c)),
                  ],
                  onChanged: (String? v) =>
                      setState(() => _licencia = v ?? _licencia),
                ),
                if (_esEdicion)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Disponible'),
                    value: _disponible,
                    onChanged: (bool v) => setState(() => _disponible = v),
                  ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
