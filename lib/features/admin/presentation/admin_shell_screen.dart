import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/responsive_shell_scaffold.dart';
import '../../administradores/presentation/administradores_screen.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/presentation/confirmar_cierre_sesion.dart';
import '../../camiones/presentation/camiones_screen.dart';
import '../../choferes/presentation/choferes_screen.dart';
import '../../flota/presentation/flota_en_vivo_section.dart';
import '../../kpis/presentation/kpis_section.dart';
import '../../licencia/presentation/notificaciones_licencia_dialog.dart';
import '../../sensores/presentation/sensores_screen.dart';
import '../../reportes/presentation/reportes_screen.dart';
import '../../rutas/presentation/rutas_section.dart';
import '../../settings/presentation/settings_screen.dart';

/// Vista base (Shell) para el rol `administrador`.
/// Incluye secciones para Mapa GPS de Flota en Vivo, Generador de Rutas
/// Dinámicas, Analítica, los mantenedores de camiones y choferes y Reportes, con
/// configuración y cierre de sesión en la cabecera.
class AdminShellScreen extends ConsumerStatefulWidget {
  const AdminShellScreen({super.key});

  @override
  ConsumerState<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends ConsumerState<AdminShellScreen> {
  int _selectedIndex = 0;

  static const List<_AdminSectionMeta> _baseSections = <_AdminSectionMeta>[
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
      title: 'Analítica y Reportes',
      shortLabel: 'Analítica',
      icon: Icons.insert_chart_outlined_rounded,
      activeIcon: Icons.insert_chart_rounded,
      subtitle:
          '12 indicadores de costos, nivel de servicio, operación y choferes.',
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
    _AdminSectionMeta(
      title: 'Sensores',
      shortLabel: 'Sensores',
      icon: Icons.sensors_outlined,
      activeIcon: Icons.sensors,
      subtitle: 'Sensores de llenado: estado, vinculación, calibración y diagnóstico.',
    ),
    _AdminSectionMeta(
      title: 'Reportes',
      shortLabel: 'Reportes',
      icon: Icons.table_chart_outlined,
      activeIcon: Icons.table_chart,
      subtitle: 'Tablas del sistema con filtros, descarga a Excel e importación de planillas.',
    ),
  ];

  static const _AdminSectionMeta _administradores = _AdminSectionMeta(
    title: 'Administradores',
    shortLabel: 'Admins',
    icon: Icons.admin_panel_settings_outlined,
    activeIcon: Icons.admin_panel_settings,
    subtitle: 'Cuentas de administrador: crear, restablecer contraseña, desactivar y 2FA.',
  );

  /// La gestión de administradores no existe en la demostración.
  List<_AdminSectionMeta> get _sections => <_AdminSectionMeta>[
    ..._baseSections,
    if (!AppConfig.demoMode) _administradores,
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
      compactTitle: 'Admin · EcoRuta',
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
        const NotificacionesLicenciaButton(),
        const SettingsButton(),
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Cerrar sesión',
          onPressed: () async {
            if (await confirmarCierreDeSesion(context)) {
              await ref.read(authProvider.notifier).logout();
            }
          },
        ),
      ],
      body: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: _selectedIndex >= _firstManagementIndex
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTheme.anchoContenidoGestion,
                    ),
                    child: switch (_selectedIndex) {
                      3 => const CamionesScreen(),
                      4 => const ChoferesScreen(),
                      5 => const SensoresScreen(),
                      6 => const ReportesScreen(),
                      _ => const AdministradoresScreen(),
                    },
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppTheme.anchoContenidoAdmin,
                    ),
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
                          const FlotaEnVivoSection()
                        else if (_selectedIndex == 1)
                          const RutasSection()
                        else
                          const KpisSection(),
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
