import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/responsive_admin_scaffold.dart';
import '../../auth/application/auth_notifier.dart';
import '../../camiones/presentation/camiones_screen.dart';
import '../../choferes/presentation/choferes_screen.dart';

/// Vista base (Shell) para el rol `administrador`.
/// Incluye secciones para Mapa GPS de Flota en Vivo, Generador de Rutas
/// Dinámicas y Paneles KPI, con cierre de sesión.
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
      shortLabel: 'Mapa GPS',
      icon: Icons.map_outlined,
      activeIcon: Icons.map,
      subtitle: 'Monitoreo GPS en tiempo real de camiones recolectores en Temuco y Padre Las Casas (actualización cada 10–15 s).',
    ),
    _AdminSectionMeta(
      title: 'Generador de Rutas Dinámicas',
      shortLabel: 'Rutas Dinámicas',
      icon: Icons.alt_route_outlined,
      activeIcon: Icons.alt_route,
      subtitle: 'Planificación y supervisión de recorridos diarios priorizando puntos con nivel de llenado alto y lleno.',
    ),
    _AdminSectionMeta(
      title: 'Paneles KPI y Reportes',
      shortLabel: 'Indicadores KPI',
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

    return ResponsiveAdminScaffold(
      title: 'Portal Administrador · EcoRuta Temuco',
      subtitle: 'Somos Terranova · Centro de Control Operativo',
      destinations: <AdminDestination>[
        for (final _AdminSectionMeta section in _sections)
          AdminDestination(
            label: section.shortLabel,
            icon: section.icon,
            selectedIcon: section.activeIcon,
          ),
      ],
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onSelectSection,
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Cerrar sesión',
          onPressed: () => ref.read(authProvider.notifier).logout(),
        ),
      ],
      body: _selectedIndex >= _firstManagementIndex
          ? Padding(
              padding: const EdgeInsets.all(24),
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
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _AdminSectionHeader(section: activeSection),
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
    );
  }
}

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

class _AdminSectionHeader extends StatelessWidget {
  const _AdminSectionHeader({required this.section});

  final _AdminSectionMeta section;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[
            AppTheme.primaryForestGreen,
            AppTheme.secondaryEcoLeafGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(section.activeIcon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  section.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  section.subtitle,
                  style: const TextStyle(
                    color: Color(0xFFE8F5E9),
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveFleetMapPlaceholder extends StatelessWidget {
  const _LiveFleetMapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.gps_fixed_rounded,
                      color: AppTheme.primaryForestGreen,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Vista de Telemetría · Temuco / Padre Las Casas (-38.7359, -72.5904)',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'En esta sección se visualiza la ubicación GPS en vivo de los camiones activos y el estado de los puntos limpios.',
                ),
                const SizedBox(height: 16),
                const Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    _MetricBadge(
                      icon: Icons.local_shipping_outlined,
                      label: 'Camiones Activos: 4 / 5',
                    ),
                    _MetricBadge(
                      icon: Icons.timer_outlined,
                      label: 'Frecuencia Polling: 10–15 s',
                    ),
                    _MetricBadge(
                      icon: Icons.location_on_outlined,
                      label: 'Cobertura: Sector Urbano y Periférico',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DynamicRoutesPlaceholder extends StatelessWidget {
  const _DynamicRoutesPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.route_rounded,
                  color: AppTheme.secondaryEcoLeafGreen,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Optimización y Despacho de Rutas Diarias',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Generación automática de recorridos priorizando exclusivamente contenedores en estado ALTO y LLENO, excluyendo puntos en nivel bajo o medio.',
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                _MetricBadge(
                  icon: Icons.priority_high_rounded,
                  label: 'Filtro Activo: Estados Alto y Lleno',
                ),
                _MetricBadge(
                  icon: Icons.assignment_turned_in_outlined,
                  label: 'Asignación Directa por Camión y Chofer',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiDashboardPlaceholder extends StatelessWidget {
  const _KpiDashboardPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.analytics_outlined,
                  color: AppTheme.operationsSlateBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tablero de Indicadores Operativos (KPI-01 a KPI-06)',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Visualización gráfica de eficiencia de recolección, tiempos de ruta, puntos atendidos por jornada y exportación de reportes ejecutivos.',
            ),
            const SizedBox(height: 16),
            const Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                _MetricBadge(
                  icon: Icons.bar_chart_rounded,
                  label: 'Indicadores: KPI-01 al KPI-06',
                ),
                _MetricBadge(
                  icon: Icons.download_outlined,
                  label: 'Exportación de Reportes Disponible',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.lightBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE5DE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: AppTheme.primaryForestGreen),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppTheme.darkSurfaceAccent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
