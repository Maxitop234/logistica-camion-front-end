import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/responsive_shell_scaffold.dart';
import '../../auth/application/auth_notifier.dart';
import '../../camiones/presentation/camiones_screen.dart';
import '../../choferes/presentation/choferes_screen.dart';
import '../../settings/presentation/settings_screen.dart';

/// Vista base (Shell) para el rol `administrador`.
/// Incluye secciones para Mapa GPS de Flota en Vivo, Generador de Rutas
/// Dinámicas, Paneles KPI y los mantenedores de camiones y choferes, con
/// configuración y cierre de sesión en la cabecera.
class AdminShellScreen extends ConsumerStatefulWidget {
  const AdminShellScreen({super.key});

  @override
  ConsumerState<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends ConsumerState<AdminShellScreen> {
  int _selectedIndex = 0;

  static const List<_AdminSectionMeta> _sections = <_AdminSectionMeta>[
    _AdminSectionMeta(
      title: 'Mapa GPS de Flota en Vivo',
      shortLabel: 'Mapa',
      icon: Icons.map_outlined,
      activeIcon: Icons.map,
      subtitle: 'Monitoreo GPS en tiempo real de camiones recolectores en Temuco y Padre Las Casas (actualización cada 10–15 s).',
    ),
    _AdminSectionMeta(
      title: 'Generador de Rutas Dinámicas',
      shortLabel: 'Rutas',
      icon: Icons.alt_route_outlined,
      activeIcon: Icons.alt_route,
      subtitle: 'Planificación y supervisión de recorridos diarios priorizando puntos con nivel de llenado alto y lleno.',
    ),
    _AdminSectionMeta(
      title: 'Paneles KPI y Reportes',
      shortLabel: 'KPI',
      icon: Icons.insert_chart_outlined_rounded,
      activeIcon: Icons.insert_chart_rounded,
      subtitle: 'Métricas operativas KPI-01 a KPI-06, cumplimiento de rutas, tonelaje recuperado y exportación de reportes.',
    ),
    _AdminSectionMeta(
      title: 'Camiones',
      shortLabel: 'Camiones',
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping,
      subtitle: 'Mantenedor de la flota de camiones recolectores.',
    ),
    _AdminSectionMeta(
      title: 'Choferes',
      shortLabel: 'Choferes',
      icon: Icons.badge_outlined,
      activeIcon: Icons.badge,
      subtitle: 'Mantenedor de choferes y sus cuentas de acceso.',
    ),
  ];

  /// Primer índice de las secciones que son pantallas completas con lista propia.
  static const int _firstManagementIndex = 3;

  void _onSelectSection(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeSection = _sections[_selectedIndex];

    return ResponsiveShellScaffold(
      title: 'Portal Administrador · EcoRuta Temuco',
      subtitle: 'Somos Terranova · Centro de Control Operativo',
      destinations: <ShellDestination>[
        for (final _AdminSectionMeta section in _sections)
          ShellDestination(
            label: section.shortLabel,
            icon: section.icon,
            selectedIcon: section.activeIcon,
          ),
      ],
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onSelectSection,
      actions: <Widget>[
        const SettingsButton(),
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Cerrar sesión',
          onPressed: () => ref.read(authProvider.notifier).logout(),
        ),
      ],
      body: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: _selectedIndex >= _firstManagementIndex
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: _selectedIndex == 3
                        ? const CamionesScreen()
                        : const ChoferesScreen(),
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        EcoHeroBanner(
                          icon: activeSection.activeIcon,
                          title: activeSection.title,
                          subtitle: activeSection.subtitle,
                        ),
                        const SizedBox(height: 20),
                        if (_selectedIndex == 0)
                          const _LiveFleetMapPlaceholder()
                        else if (_selectedIndex == 1)
                          const _DynamicRoutesPlaceholder()
                        else
                          const _KpiDashboardPlaceholder(),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Datos de una sección del portal (textos e íconos del menú y del banner).
class _AdminSectionMeta {
  const _AdminSectionMeta({
    required this.title,
    required this.shortLabel,
    required this.icon,
    required this.activeIcon,
    required this.subtitle,
  });

  final String title;
  final String shortLabel;
  final IconData icon;
  final IconData activeIcon;
  final String subtitle;
}

/// Tarjeta con ícono y título usada por las secciones aún sin backend.
class _PlaceholderCard extends StatelessWidget {
  const _PlaceholderCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.chips,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(description),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 12, children: chips),
        ],
      ),
    );
  }
}

/// Sección Mapa: resumen de telemetría (el mapa real depende del backend).
class _LiveFleetMapPlaceholder extends StatelessWidget {
  const _LiveFleetMapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderCard(
      icon: Icons.gps_fixed_rounded,
      title:
          'Vista de Telemetría · Temuco / Padre Las Casas (-38.7359, -72.5904)',
      description: 'En esta sección se visualiza la ubicación GPS en vivo de los camiones activos y el estado de los puntos limpios.',
      chips: <Widget>[
        EcoInfoChip(
          icon: Icons.local_shipping_outlined,
          label: 'Camiones Activos: 4 / 5',
        ),
        EcoInfoChip(
          icon: Icons.timer_outlined,
          label: 'Frecuencia Polling: 10–15 s',
        ),
        EcoInfoChip(
          icon: Icons.location_on_outlined,
          label: 'Cobertura: Sector Urbano y Periférico',
        ),
      ],
    );
  }
}

/// Sección Rutas: resumen del despacho (el panel real depende del backend).
class _DynamicRoutesPlaceholder extends StatelessWidget {
  const _DynamicRoutesPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderCard(
      icon: Icons.route_rounded,
      title: 'Optimización y Despacho de Rutas Diarias',
      description: 'Generación automática de recorridos priorizando exclusivamente contenedores en estado ALTO y LLENO, excluyendo puntos en nivel bajo o medio.',
      chips: <Widget>[
        EcoInfoChip(
          icon: Icons.priority_high_rounded,
          label: 'Filtro Activo: Estados Alto y Lleno',
        ),
        EcoInfoChip(
          icon: Icons.assignment_turned_in_outlined,
          label: 'Asignación Directa por Camión y Chofer',
        ),
      ],
    );
  }
}

/// Sección KPI: resumen del tablero (los gráficos llegan en la etapa de cierre).
class _KpiDashboardPlaceholder extends StatelessWidget {
  const _KpiDashboardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const _PlaceholderCard(
      icon: Icons.analytics_outlined,
      title: 'Tablero de Indicadores Operativos (KPI-01 a KPI-06)',
      description: 'Visualización gráfica de eficiencia de recolección, tiempos de ruta, puntos atendidos por jornada y exportación de reportes ejecutivos.',
      chips: <Widget>[
        EcoInfoChip(
          icon: Icons.bar_chart_rounded,
          label: 'Indicadores: KPI-01 al KPI-06',
        ),
        EcoInfoChip(
          icon: Icons.download_outlined,
          label: 'Exportación de Reportes Disponible',
        ),
      ],
    );
  }
}
