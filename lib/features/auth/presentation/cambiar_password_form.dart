import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/security/generador_password.dart';
import '../../../core/widgets/campo_password.dart';
import '../data/cuenta_repository.dart';

/// Formulario «contraseña actual + nueva + confirmación». Lo usan la pantalla
/// obligatoria del primer ingreso y el diálogo de Configuración.
class CambiarPasswordForm extends ConsumerStatefulWidget {
  const CambiarPasswordForm({required this.onListo, super.key});

  /// Se llama cuando el backend aceptó el cambio.
  final Future<void> Function() onListo;

  @override
  ConsumerState<CambiarPasswordForm> createState() =>
      _CambiarPasswordFormState();
}

class _CambiarPasswordFormState extends ConsumerState<CambiarPasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(cuentaRepositoryProvider)
          .cambiarPassword(
            actual: _actual.text,
            nueva: _nueva.text,
            confirmacion: _confirmacion.text,
          );
      await widget.onListo();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: <Widget>[
          CampoPassword(
            controller: _actual,
            label: 'Contraseña actual',
            textInputAction: TextInputAction.next,
            validator: (String? v) =>
                (v == null || v.isEmpty) ? 'Campo obligatorio' : null,
          ),
          CampoPassword(
            controller: _nueva,
            label: 'Contraseña nueva (mínimo $largoMinimoPassword)',
            textInputAction: TextInputAction.next,
            validator: validarPasswordNueva,
          ),
          CampoPassword(
            controller: _confirmacion,
            label: 'Repite la contraseña nueva',
            textInputAction: TextInputAction.done,
            onSubmitted: _guardar,
            validator: (String? v) =>
                v != _nueva.text ? 'Las contraseñas no coinciden' : null,
          ),
          if (_error != null)
            Text(_error!, style: TextStyle(color: scheme.error)),
          FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: const Text('Cambiar contraseña'),
          ),
        ],
      ),
    );
  }
}
