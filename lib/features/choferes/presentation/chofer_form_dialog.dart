import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/security/generador_password.dart';
import '../../../core/widgets/campo_password.dart';
import '../../../core/widgets/secreto_una_vez_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';

/// Abre el formulario para crear un chofer o editar [chofer].
Future<void> showChoferFormDialog(BuildContext context, {Chofer? chofer}) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _ChoferFormDialog(chofer: chofer),
    );

/// Diálogo con el formulario del chofer organizado por secciones: datos
/// personales y cuenta/licencia (sin mezclar disponibilidad ni baja).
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
  late final TextEditingController _email;
  final _password = TextEditingController();
  final _rut = TextEditingController();
  String? _licencia;
  bool _generarPassword = false;
  bool _pedirCambio = true;
  bool _passwordVisible = false;
  bool _saving = false;
  String? _error;

  bool get _esEdicion => widget.chofer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.chofer;
    _nombre = TextEditingController(text: c?.nombre);
    _telefono = TextEditingController(text: c?.telefono);
    _email = TextEditingController(text: c?.email);
    _licencia = c?.licenciaClase;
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
      if (!_esEdicion || _email.text.trim() != widget.chofer!.email)
        'email': _email.text.trim(),
      if (!_esEdicion) 'password': _password.text,
      if (!_esEdicion) 'debe_cambiar_password': _pedirCambio,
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

  Future<void> _restablecer() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Restablecer contraseña'),
        content: const Text(
          '¿Seguro? El chofer deberá usar la nueva contraseña y se cerrarán sus sesiones abiertas.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Restablecer'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final nueva = await ref
          .read(choferesProvider.notifier)
          .restablecerPassword(widget.chofer!.id);
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      await mostrarSecretoUnaVez(
        context,
        titulo: 'Nueva contraseña',
        explicacion: 'Entrégasela al chofer. Tendrá que cambiarla al ingresar.',
        secreto: nueva,
      );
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
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(_esEdicion ? 'Editar chofer' : 'Nuevo chofer'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: <Widget>[
                const SizedBox(height: 2),
                _EncabezadoSeccion(
                  icono: Icons.badge_outlined,
                  titulo: 'Datos personales',
                  color: scheme.primary,
                ),
                TextFormField(
                  controller: _nombre,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                  validator: _requerido,
                ),
                if (!_esEdicion)
                  TextFormField(
                    controller: _rut,
                    decoration: const InputDecoration(
                      labelText: 'RUT',
                      hintText: '12.345.678-5',
                    ),
                    validator: _requerido,
                  ),
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                Divider(height: 12, color: scheme.outlineVariant),
                _EncabezadoSeccion(
                  icono: Icons.verified_user_outlined,
                  titulo: _esEdicion ? 'Licencia' : 'Cuenta y licencia',
                  color: scheme.primary,
                ),
                EcoSelectField<String?>(
                  label: 'Clase de licencia',
                  value: _licencia,
                  options: <String?, String>{
                    null: 'Pendiente',
                    for (final String c in licenciaClases) c: c,
                  },
                  onChanged: (String? v) => setState(() => _licencia = v),
                ),
                Divider(height: 12, color: scheme.outlineVariant),
                _EncabezadoSeccion(
                  icono: Icons.key_outlined,
                  titulo: 'Acceso',
                  color: scheme.primary,
                ),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo de acceso',
                  ),
                  validator: (String? v) => (v == null || !v.contains('@'))
                      ? 'Ingresa un correo válido'
                      : null,
                ),
                if (_esEdicion)
                  Text(
                    'Cambiar el correo cierra las sesiones abiertas del chofer.',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                if (!_esEdicion) ...<Widget>[
                  SegmentedButton<bool>(
                    showSelectedIcon: true,
                    style: const ButtonStyle(
                      minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                    ),
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        label: Text('Escribirla'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        label: Text('Generarla'),
                      ),
                    ],
                    selected: <bool>{_generarPassword},
                    onSelectionChanged: (Set<bool> s) => setState(() {
                      _generarPassword = s.first;
                      _passwordVisible = s.first;
                      _password.text = s.first ? generarPasswordSegura() : '';
                    }),
                  ),
                  CampoPassword(
                    key: ValueKey<bool>(_passwordVisible),
                    controller: _password,
                    label: 'Contraseña',
                    helperText: _generarPassword
                        ? 'Anótala: no se vuelve a mostrar'
                        : 'Mínimo $largoMinimoPassword caracteres',
                    visibleInicial: _passwordVisible,
                    validator: validarPasswordNueva,
                  ),
                  if (_generarPassword)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(
                          () => _password.text = generarPasswordSegura(),
                        ),
                        icon: const Icon(Icons.auto_fix_high),
                        label: const Text('Generar otra'),
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _pedirCambio,
                    onChanged: (bool? v) =>
                        setState(() => _pedirCambio = v ?? true),
                    title: const Text('Pedir que la cambie al primer ingreso'),
                  ),
                ] else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : _restablecer,
                      icon: const Icon(Icons.lock_reset),
                      label: const Text('Restablecer contraseña'),
                    ),
                  ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 14, color: scheme.error),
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

class _EncabezadoSeccion extends StatelessWidget {
  const _EncabezadoSeccion({
    required this.icono,
    required this.titulo,
    required this.color,
  });

  final IconData icono;
  final String titulo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          titulo,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
