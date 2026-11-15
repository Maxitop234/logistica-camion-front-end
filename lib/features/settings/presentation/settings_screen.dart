import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_mode_notifier.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';

/// Botón de la cabecera que abre la pantalla de Configuración.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.settings_outlined),
      tooltip: 'Configuración',
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
    );
  }
}

/// Configuración de la app: por ahora, el modo de tema (Claro / Oscuro /
/// Según el sistema). La elección se guarda en SharedPreferences.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = ref.watch(themeModeProvider);
    final textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const EcoHeroBanner(
                    icon: Icons.palette_outlined,
                    title: 'Apariencia',
                    subtitle: 'Elige cómo quieres ver EcoRuta. Se recuerda al abrir la app de nuevo.',
                  ),
                  const SizedBox(height: 20),
                  EcoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Tema',
                          style: textos.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const <ButtonSegment<ThemeMode>>[
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined),
                                label: Text('Claro'),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined),
                                label: Text('Oscuro'),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_outlined),
                                label: Text('Sistema'),
                              ),
                            ],
                            selected: <ThemeMode>{modo},
                            onSelectionChanged: (Set<ThemeMode> elegido) => ref
                                .read(themeModeProvider.notifier)
                                .setMode(elegido.first),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sistema sigue el modo claro u oscuro del dispositivo.',
                          style: textos.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Center(child: EcoLogo(size: 56)),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'EcoRuta Temuco · Somos Terranova',
                      style: textos.bodySmall,
                    ),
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
