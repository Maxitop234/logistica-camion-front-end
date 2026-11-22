import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_card.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/domain/auth_session.dart';
import '../../auth/presentation/cambiar_password_form.dart';
import '../../auth/presentation/dos_pasos_dialogs.dart';

/// Tarjeta «Seguridad» de Configuración: cambio de contraseña (admin y
/// chofer) y verificación en dos pasos (solo administrador). Las cuentas
/// sembradas de la demostración ven estas opciones deshabilitadas.
class SeccionSeguridad extends ConsumerWidget {
  const SeccionSeguridad({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authProvider);
    if (session == null) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    final bloqueada = session.cuentaProtegida;
    final esAdmin = session.role == UserRole.administrador;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.lock_outline_rounded, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                'Seguridad',
                style: textos.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (bloqueada)
            Text(
              'No disponible en la demostración.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.password_rounded),
            title: const Text('Cambiar contraseña'),
            subtitle: const Text(
              'Pide la contraseña actual. Cierra tus otras sesiones.',
            ),
            enabled: !bloqueada,
            onTap: bloqueada
                ? null
                : () => showEcoDialog<void>(
                    context: context,
                    builder: (BuildContext ctx) =>
                        const _CambiarPasswordDialog(),
                  ),
          ),
          if (esAdmin)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.shield_outlined),
              title: const Text('Verificación en dos pasos'),
              subtitle: Text(
                session.dosPasosActivo
                    ? 'Activa. El inicio de sesión pide el código de tu app autenticadora.'
                    : 'Inactiva. Agrega una app autenticadora para proteger tu cuenta.',
              ),
              trailing: Chip(
                label: Text(session.dosPasosActivo ? 'Activa' : 'Inactiva'),
              ),
              enabled: !bloqueada,
              onTap: bloqueada
                  ? null
                  : () => session.dosPasosActivo
                        ? mostrarDesactivarDosPasos(context)
                        : mostrarActivarDosPasos(context),
            ),
        ],
      ),
    );
  }
}

class _CambiarPasswordDialog extends StatelessWidget {
  const _CambiarPasswordDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cambiar contraseña'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: CambiarPasswordForm(
            onListo: () async {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Contraseña actualizada. Se cerraron tus otras sesiones.',
                  ),
                ),
              );
            },
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
