import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/campo_password.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/secreto_una_vez_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../auth/application/auth_notifier.dart';
import '../data/administradores_repository.dart';
import '../domain/administrador.dart';

/// Gestión de administradores (solo con `APP_DEMO_MODE=false`): crear,
/// restablecer contraseña, desactivar/reactivar y quitar el 2FA de otra
/// cuenta, siempre confirmando la contraseña propia.
class AdministradoresScreen extends ConsumerWidget {
  const AdministradoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(administradoresProvider);
    final miId = ref.watch(authProvider)?.userId;
    return lista.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object e, StackTrace _) => ErrorRetry(
        message: e is ApiException ? e.message : 'No se pudo cargar.',
        onRetry: () => ref.invalidate(administradoresProvider),
      ),
      data: (List<Administrador> admins) => ListView(
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => _nuevo(context, ref),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Nuevo administrador'),
            ),
          ),
          const SizedBox(height: 12),
          for (final Administrador a in admins)
            _FilaAdministrador(admin: a, esYo: a.userId == miId),
        ],
      ),
    );
  }

  Future<void> _nuevo(BuildContext context, WidgetRef ref) async {
    final datos = await showEcoDialog<_DatosNuevo>(
      context: context,
      builder: (BuildContext ctx) => const _NuevoAdministradorDialog(),
    );
    if (datos == null || !context.mounted) {
      return;
    }
    await _ejecutar(context, ref, () async {
      final temporal = await ref
          .read(administradoresRepositoryProvider)
          .crear(
            nombre: datos.nombre,
            email: datos.email,
            cargo: datos.cargo,
            passwordPropia: datos.passwordPropia,
          );
      await ref.read(administradoresProvider.notifier).refrescar();
      return temporal;
    }, titulo: 'Administrador creado');
  }
}

/// Ejecuta [accion]; si devuelve una contraseña temporal la muestra una vez y
/// si falla muestra el error.
Future<void> _ejecutar(
  BuildContext context,
  WidgetRef ref,
  Future<String?> Function() accion, {
  required String titulo,
}) async {
  try {
    final temporal = await accion();
    if (temporal != null && context.mounted) {
      await mostrarSecretoUnaVez(
        context,
        titulo: titulo,
        explicacion: 'Contraseña temporal: deberá cambiarla al ingresar. Entrégasela por un canal seguro.',
        secreto: temporal,
      );
    }
  } on ApiException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _FilaAdministrador extends ConsumerWidget {
  const _FilaAdministrador({required this.admin, required this.esYo});

  final Administrador admin;
  final bool esYo;

  Future<void> _confirmar(
    BuildContext context,
    WidgetRef ref, {
    required String titulo,
    required String explicacion,
    required Future<String?> Function(String passwordPropia) accion,
    String? tituloResultado,
  }) async {
    final password = await showEcoDialog<String>(
      context: context,
      builder: (BuildContext ctx) =>
          _PasswordPropiaDialog(titulo: titulo, explicacion: explicacion),
    );
    if (password == null || !context.mounted) {
      return;
    }
    await _ejecutar(context, ref, () async {
      final r = await accion(password);
      await ref.read(administradoresProvider.notifier).refrescar();
      return r;
    }, titulo: tituloResultado ?? titulo);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(administradoresRepositoryProvider);
    final scheme = Theme.of(context).colorScheme;
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${admin.nombre}${esYo ? ' (tú)' : ''}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Chip(label: Text(admin.isActive ? 'Activo' : 'Desactivado')),
            ],
          ),
          Text(admin.email),
          Text(
            <String>[
              if (admin.cargo != null) admin.cargo!,
              admin.dosPasosActivo ? '2FA activo' : '2FA inactivo',
              if (admin.debeCambiarPassword) 'Debe cambiar su contraseña',
            ].join(' · '),
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          if (!esYo)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton(
                  onPressed: () => _confirmar(
                    context,
                    ref,
                    titulo: 'Restablecer contraseña',
                    explicacion:
                        '¿Seguro? ${admin.nombre} tendrá una contraseña temporal y se cerrarán sus sesiones. Confirma con tu contraseña.',
                    tituloResultado: 'Nueva contraseña temporal',
                    accion: (String p) => repo.restablecerPassword(admin.id, p),
                  ),
                  child: const Text('Restablecer contraseña'),
                ),
                if (admin.isActive)
                  OutlinedButton(
                    onPressed: () => _confirmar(
                      context,
                      ref,
                      titulo: 'Desactivar administrador',
                      explicacion: 'No podrá iniciar sesión. Confirma con tu contraseña.',
                      accion: (String p) async {
                        await repo.desactivar(admin.id, p);
                        return null;
                      },
                    ),
                    child: const Text('Desactivar'),
                  )
                else
                  OutlinedButton(
                    onPressed: () => _confirmar(
                      context,
                      ref,
                      titulo: 'Reactivar administrador',
                      explicacion: 'Confirma con tu contraseña.',
                      accion: (String p) async {
                        await repo.reactivar(admin.id, p);
                        return null;
                      },
                    ),
                    child: const Text('Reactivar'),
                  ),
                if (admin.dosPasosActivo)
                  OutlinedButton(
                    onPressed: () => _confirmar(
                      context,
                      ref,
                      titulo: 'Quitar verificación en dos pasos',
                      explicacion:
                          'Se desactivará el 2FA de ${admin.nombre} y se cerrarán sus sesiones. Confirma con tu contraseña.',
                      accion: (String p) async {
                        await repo.quitarDosPasos(admin.id, p);
                        return null;
                      },
                    ),
                    child: const Text('Quitar 2FA'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PasswordPropiaDialog extends StatefulWidget {
  const _PasswordPropiaDialog({
    required this.titulo,
    required this.explicacion,
  });

  final String titulo;
  final String explicacion;

  @override
  State<_PasswordPropiaDialog> createState() => _PasswordPropiaDialogState();
}

class _PasswordPropiaDialogState extends State<_PasswordPropiaDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _aceptar() {
    if (_password.text.isNotEmpty) {
      Navigator.of(context).pop(_password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: <Widget>[
            Text(widget.explicacion),
            CampoPassword(
              controller: _password,
              label: 'Tu contraseña',
              onSubmitted: _aceptar,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _aceptar, child: const Text('Confirmar')),
      ],
    );
  }
}

class _DatosNuevo {
  const _DatosNuevo({
    required this.nombre,
    required this.email,
    required this.cargo,
    required this.passwordPropia,
  });

  final String nombre;
  final String email;
  final String? cargo;
  final String passwordPropia;
}

class _NuevoAdministradorDialog extends StatefulWidget {
  const _NuevoAdministradorDialog();

  @override
  State<_NuevoAdministradorDialog> createState() =>
      _NuevoAdministradorDialogState();
}

class _NuevoAdministradorDialogState extends State<_NuevoAdministradorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _email = TextEditingController();
  final _cargo = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _email.dispose();
    _cargo.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  void _aceptar() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(
        _DatosNuevo(
          nombre: _nombre.text.trim(),
          email: _email.text.trim().toLowerCase(),
          cargo: _cargo.text.trim().isEmpty ? null : _cargo.text.trim(),
          passwordPropia: _password.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo administrador'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: <Widget>[
                const SizedBox(height: 2),
                TextFormField(
                  controller: _nombre,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                  validator: _requerido,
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
                TextFormField(
                  controller: _cargo,
                  decoration: const InputDecoration(
                    labelText: 'Cargo (opcional)',
                  ),
                ),
                const Text(
                  'Se generará una contraseña temporal que deberá cambiar al ingresar.',
                ),
                CampoPassword(
                  controller: _password,
                  label: 'Tu contraseña (para confirmar)',
                  validator: _requerido,
                  onSubmitted: _aceptar,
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
        FilledButton(onPressed: _aceptar, child: const Text('Crear')),
      ],
    );
  }
}
