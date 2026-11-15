import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_notifier.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../../core/zoom/zoomed_view.dart';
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

/// Cuánto se agranda Configuración en pantallas anchas (además de la escala
/// base de la app).
const double _escalaAncha = 1.3;

/// Configuración de la app: por ahora, el modo de tema (Claro / Oscuro /
/// Según el sistema). La elección se guarda en SharedPreferences.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = ref.watch(themeModeProvider);
    final textos = Theme.of(context).textTheme;

    // Configuración queda fuera del zoom del portal, pero en pantallas anchas
    // se muestra un poco más grande (si no, se ve muy pequeña).
    final ancho = EcoBaseScale.of(context) > 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: SafeArea(
        child: ZoomedView(
          scale: ancho ? _escalaAncha : 1,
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
                          // Tres opciones con el ícono arriba y el texto abajo,
                          // para que el texto no se corte en pantallas angostas.
                          Row(
                            children: <Widget>[
                              for (final _OpcionTema o
                                  in _opciones) ...<Widget>[
                                if (o != _opciones.first)
                                  const SizedBox(width: 8),
                                Expanded(
                                  child: _OpcionTemaTile(
                                    opcion: o,
                                    seleccionada: modo == o.modo,
                                    onTap: () => ref
                                        .read(themeModeProvider.notifier)
                                        .setMode(o.modo),
                                  ),
                                ),
                              ],
                            ],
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
      ),
    );
  }
}

/// Una opción del selector de tema.
class _OpcionTema {
  const _OpcionTema(this.modo, this.icono, this.texto);

  final ThemeMode modo;
  final IconData icono;
  final String texto;
}

const List<_OpcionTema> _opciones = <_OpcionTema>[
  _OpcionTema(ThemeMode.light, Icons.light_mode_outlined, 'Claro'),
  _OpcionTema(ThemeMode.dark, Icons.dark_mode_outlined, 'Oscuro'),
  _OpcionTema(ThemeMode.system, Icons.brightness_auto_outlined, 'Sistema'),
];

/// Casilla del selector: ícono arriba, texto abajo; resalta la seleccionada.
class _OpcionTemaTile extends StatelessWidget {
  const _OpcionTemaTile({
    required this.opcion,
    required this.seleccionada,
    required this.onTap,
  });

  final _OpcionTema opcion;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = seleccionada ? scheme.onPrimaryContainer : scheme.onSurface;
    return Semantics(
      button: true,
      selected: seleccionada,
      child: Material(
        color: seleccionada
            ? scheme.primaryContainer
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppTheme.radioControl),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radioControl),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(opcion.icono, color: color),
                const SizedBox(height: 6),
                Text(
                  opcion.texto,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: color,
                    fontWeight: seleccionada
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
