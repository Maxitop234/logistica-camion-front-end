import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Destino de navegación del portal administrador.
class AdminDestination {
  const AdminDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Layout del administrador: menú lateral fijo en pantallas anchas (>= 850 px)
/// y drawer en teléfonos.
class ResponsiveAdminScaffold extends StatelessWidget {
  const ResponsiveAdminScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.actions = const <Widget>[],
  });

  /// Ancho mínimo para mostrar el menú lateral fijo.
  static const double wideBreakpoint = 850;
  static const double extendedBreakpoint = 1080;

  final String title;
  final String subtitle;
  final List<AdminDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = constraints.maxWidth >= wideBreakpoint;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppTheme.primaryForestGreen,
            foregroundColor: Colors.white,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFD4EFDF),
                  ),
                ),
              ],
            ),
            actions: actions,
          ),
          drawer: isWide
              ? null
              : NavigationDrawer(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (int index) {
                    Navigator.of(context).pop();
                    onDestinationSelected(index);
                  },
                  children: <Widget>[
                    const SizedBox(height: 16),
                    for (final AdminDestination d in destinations)
                      NavigationDrawerDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                  ],
                ),
          body: Row(
            children: <Widget>[
              if (isWide)
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  extended: constraints.maxWidth >= extendedBreakpoint,
                  backgroundColor: Colors.white,
                  selectedIconTheme: const IconThemeData(
                    color: AppTheme.primaryForestGreen,
                  ),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.primaryForestGreen,
                    fontWeight: FontWeight.w700,
                  ),
                  destinations: <NavigationRailDestination>[
                    for (final AdminDestination d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      ),
                  ],
                ),
              if (isWide) const VerticalDivider(width: 1, thickness: 1),
              Expanded(child: SafeArea(child: body)),
            ],
          ),
        );
      },
    );
  }
}
