import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'eco_logo.dart';
import 'eco_motion.dart';

/// Destino de navegación (una sección) de un portal.
class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Estructura común de los portales (administrador y chofer).
///
/// Cambia según el ancho disponible (`LayoutBuilder`):
/// - Pantallas anchas (>= [wideBreakpoint]): menú lateral (`NavigationRail`)
///   dentro de un panel redondeado.
/// - Celulares: barra inferior (`NavigationBar`).
/// La cabecera lleva el logo, el título y las [actions] (configuración,
/// cerrar sesión). El contenido cambia con un fundido corto.
class ResponsiveShellScaffold extends StatelessWidget {
  const ResponsiveShellScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.actions = const <Widget>[],
  });

  /// Ancho mínimo para mostrar el menú lateral en vez de la barra inferior.
  static const double wideBreakpoint = 850;

  /// Ancho desde el que el menú lateral se muestra extendido (con texto).
  static const double extendedBreakpoint = 1080;

  final String title;
  final String subtitle;
  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// Contenido de la sección activa. Debe tener una `key` distinta por
  /// sección para que el fundido se dispare.
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = constraints.maxWidth >= wideBreakpoint;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 68,
            titleSpacing: 16,
            title: Row(
              children: <Widget>[
                const EcoLogo(size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textos.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textos.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: <Widget>[...actions, const SizedBox(width: 8)],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  destinations: <Widget>[
                    for (final ShellDestination d in destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                  ],
                ),
          body: Row(
            children: <Widget>[
              if (isWide)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 0, 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(
                        AppTheme.radioTarjeta,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        AppTheme.radioTarjeta,
                      ),
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: onDestinationSelected,
                        extended: constraints.maxWidth >= extendedBreakpoint,
                        destinations: <NavigationRailDestination>[
                          for (final ShellDestination d in destinations)
                            NavigationRailDestination(
                              icon: Icon(d.icon),
                              selectedIcon: Icon(d.selectedIcon),
                              label: Text(d.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: EcoFadeSwitcher(child: body),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
