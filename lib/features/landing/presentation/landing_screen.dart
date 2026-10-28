import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../admin/presentation/admin_shell_screen.dart';
import '../../driver/presentation/driver_shell_screen.dart';

/// Pantalla de inicio (Landing Page) 100% offline para EcoRuta Temuco
/// (Somos Terranova). Sirve como punto de entrada para seleccionar el perfil
/// operativo: Portal Administrador o App Chofer en Terreno.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _navigateToAdmin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const AdminShellScreen(),
      ),
    );
  }

  void _navigateToDriver(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const DriverShellScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightBackground,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final isDesktop = constraints.maxWidth >= 850;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 36 : 20,
                vertical: isDesktop ? 40 : 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _TopStatusHeader(),
                      const SizedBox(height: 24),
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Expanded(
                              flex: 11,
                              child: _HeroBrandingSection(isDesktop: true),
                            ),
                            const SizedBox(width: 28),
                            Expanded(
                              flex: 10,
                              child: _RoleSelectionSection(
                                onSelectAdmin: () => _navigateToAdmin(context),
                                onSelectDriver: () =>
                                    _navigateToDriver(context),
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            const _HeroBrandingSection(isDesktop: false),
                            const SizedBox(height: 24),
                            _RoleSelectionSection(
                              onSelectAdmin: () => _navigateToAdmin(context),
                              onSelectDriver: () => _navigateToDriver(context),
                            ),
                          ],
                        ),
                      const SizedBox(height: 32),
                      const _OperationalFooter(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopStatusHeader extends StatelessWidget {
  const _TopStatusHeader();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 0,
              height: 0,
              decoration: const BoxDecoration(color: AppTheme.ecoLeafHighlight),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'TERRANOVA TRUNKAY · TEMUCO Y PADRE LAS CASAS',
                style: TextStyle(
                  color: AppTheme.primaryForestGreen,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFD4EFDF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppTheme.secondaryEcoLeafGreen.withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.offline_bolt_rounded,
                size: 16,
                color: AppTheme.primaryForestGreen,
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Modo Local / Sin Conexión Activo',
                  style: TextStyle(
                    color: AppTheme.primaryForestGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroBrandingSection extends StatelessWidget {
  const _HeroBrandingSection({required this.isDesktop});

  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 36 : 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[
            AppTheme.darkSurfaceAccent,
            AppTheme.primaryForestGreen,
            AppTheme.secondaryEcoLeafGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppTheme.primaryForestGreen.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 76,
                height: 76,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      Colors.white.withValues(alpha: 0.98),
                      const Color(0xFFE8F5E9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.ecoLeafHighlight.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/logo.avif',
                    fit: BoxFit.contain,
                    semanticLabel: 'Logo Somos Terranova EcoRuta Temuco',
                    errorBuilder:
                        (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) {
                          return const Icon(
                            Icons.recycling_rounded,
                            color: AppTheme.primaryForestGreen,
                            size: 40,
                          );
                        },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                  ),
                  child: const Text(
                    'Somos Terranova · Gestión de Flota y Recolección Inteligente',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            'EcoRuta Temuco',
            style: TextStyle(
              color: Colors.white,
              fontSize: isDesktop ? 40 : 32,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Plataforma integral para la logística de camiones recolectores, supervisión satelital en tiempo real y atención priorizada de puntos limpios en La Araucanía.',
            style: TextStyle(
              color: Color(0xFFE6F4EA),
              fontSize: 15,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _FeaturePreviewChip extends StatelessWidget {
  const _FeaturePreviewChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: const Color(0xFFA5D6A7)),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelectionSection extends StatelessWidget {
  const _RoleSelectionSection({
    required this.onSelectAdmin,
    required this.onSelectDriver,
  });

  final VoidCallback onSelectAdmin;
  final VoidCallback onSelectDriver;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'SELECCIÓN DE PERFIL OPERATIVO',
            style: TextStyle(
              color: AppTheme.secondaryEcoLeafGreen,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 16),
          child: Text(
            'Ingresa al módulo correspondiente a tu función en ruta o central',
            style: TextStyle(
              color: AppTheme.darkSurfaceAccent,
              fontWeight: FontWeight.w800,
              fontSize: 20,
              height: 1.25,
            ),
          ),
        ),
        _RoleEntryCard(
          roleBadge: 'PERFIL: ADMINISTRADOR',
          title: 'Portal Administrador',
          description: 'Seguimiento GPS de camiones en tiempo real, generación y supervisión de rutas dinámicas (estados alto y lleno) y paneles de indicadores KPI con exportación.',
          accentColor: AppTheme.primaryForestGreen,
          secondaryAccentColor: AppTheme.secondaryEcoLeafGreen,
          icon: Icons.admin_panel_settings_rounded,
          highlights: const <String>[
            'Mapa GPS de Flota (10–15 s)',
            'Despacho de Rutas Dinámicas',
            'Reportes KPI-01 a KPI-06',
          ],
          onTap: onSelectAdmin,
        ),
        const SizedBox(height: 16),
        _RoleEntryCard(
          roleBadge: 'PERFIL: CHOFER',
          title: 'App Chofer en Terreno',
          description: 'Navegación de ruta diaria asignada, transmisión de coordenadas GPS en vivo y registro de puntos recolectados con almacenamiento local sin conexión.',
          accentColor: AppTheme.operationsSlateBlue,
          secondaryAccentColor: const Color(0xFF2B6CB0),
          icon: Icons.local_shipping_rounded,
          highlights: const <String>[
            'Hoja de Ruta Diaria',
            'Registro Offline (Cola Drift)',
            'Telemetría GPS Activa',
          ],
          onTap: onSelectDriver,
        ),
      ],
    );
  }
}

class _RoleEntryCard extends StatelessWidget {
  const _RoleEntryCard({
    required this.roleBadge,
    required this.title,
    required this.description,
    required this.accentColor,
    required this.secondaryAccentColor,
    required this.icon,
    required this.highlights,
    required this.onTap,
  });

  final String roleBadge;
  final String title;
  final String description;
  final Color accentColor;
  final Color secondaryAccentColor;
  final IconData icon;
  final List<String> highlights;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shadowColor: accentColor.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: accentColor.withValues(alpha: 0.28),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[accentColor, secondaryAccentColor],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            roleBadge,
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppTheme.darkSurfaceAccent,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: accentColor,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                description,
                style: const TextStyle(
                  color: Color(0xFF3E5046),
                  fontSize: 13.8,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: highlights
                    .map(
                      (String item) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.lightBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.20),
                          ),
                        ),
                        child: Text(
                          item,
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.8,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OperationalFooter extends StatelessWidget {
  const _OperationalFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCE5DE)),
      ),
      child: const Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.recycling_rounded,
                size: 18,
                color: AppTheme.primaryForestGreen,
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Estados de puntos soportados: Vacío · Bajo · Medio · Alto · Lleno',
                  style: TextStyle(
                    color: Color(0xFF43564B),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
