import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../application/auth_notifier.dart';
import 'confirmar_cierre_sesion.dart';
import 'cambiar_password_form.dart';

/// Pantalla obligatoria tras el login cuando la cuenta debe cambiar su
/// contraseña (primer ingreso o restablecida por un administrador).
class CambiarPasswordScreen extends ConsumerWidget {
  const CambiarPasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: <Widget>[
                  const Center(child: EcoLogo(size: 72)),
                  Text(
                    'Elige una contraseña nueva',
                    textAlign: TextAlign.center,
                    style: textos.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Por seguridad debes cambiar la contraseña que te entregaron antes de usar la app.',
                    textAlign: TextAlign.center,
                    style: textos.bodyMedium,
                  ),
                  EcoCard(
                    padding: const EdgeInsets.all(24),
                    child: CambiarPasswordForm(
                      onListo: () =>
                          ref.read(authProvider.notifier).passwordCambiada(),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (await confirmarCierreDeSesion(context)) {
                        await ref.read(authProvider.notifier).logout();
                      }
                    },
                    child: const Text('Cerrar sesión'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
