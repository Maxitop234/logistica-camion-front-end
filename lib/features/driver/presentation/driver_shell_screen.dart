import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/responsive_shell_scaffold.dart';
import '../../actualizaciones/presentation/aviso_version_dialog.dart';
import '../../desvios/application/desvios_notifiers.dart';
import '../../desvios/presentation/desvios_chofer_section.dart';
import '../../licencia/application/licencia_notifiers.dart';
import '../../licencia/presentation/mi_licencia_section.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/location_broadcaster_notifier.dart';
import '../application/ruta_activa_notifier.dart';
import 'cola_offline_widgets.dart';
import 'mi_ruta_section.dart';
import 'notificaciones_chofer_dialog.dart';
import 'perfil_chofer.dart';
import 'recoleccion_section.dart';

/// Vista base (Shell) para el rol `chofer`.
/// Tres secciones: "Mi ruta" (ruta del día, siguiente parada, mapa y GPS),
/// "Recolección" (registro de paradas con cola offline) y "Mi licencia"
/// (carga y verificación de Hoja de Vida del Conductor), con configuración y
/// cierre de sesión en la cabecera.
class DriverShellScreen extends ConsumerStatefulWidget {
  const DriverShellScreen({super.key});

  @override
  ConsumerState<DriverShellScreen> createState() => _DriverShellScreenState();
}

class _DriverShellScreenState extends ConsumerState<DriverShellScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        avisarVersionNueva(context, ref);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // La transmisión GPS vive con el portal: retoma lo que quedó sin enviar
    // aunque no haya ruta ni se abra «Mi ruta».
    ref.listen(locationBroadcasterProvider, (_, _) {});
    final patente = ref.watch(
      rutaActivaProvider.select(
        (AsyncValue<JornadaChofer> j) => j.value?.ruta?.camionPatente,
      ),
    );
    return ResponsiveShellScaffold(
      title: 'App Chofer en Terreno · EcoRuta Temuco',
      // En celular la cabecera también lleva el avatar del perfil.
      compactTitle: 'App Chofer · EcoRuta',
      subtitle: patente == null
          ? 'Operación offline-first'
          : 'Camión asignado: $patente · Operación offline-first',
      destinations: const <ShellDestination>[
        ShellDestination(
          label: 'Mi ruta',
          icon: Icons.route_outlined,
          selectedIcon: Icons.route_rounded,
        ),
        ShellDestination(
          label: 'Recolección',
          icon: Icons.checklist_outlined,
          selectedIcon: Icons.checklist_rtl_rounded,
        ),
        ShellDestination(
          label: 'Mi licencia',
          icon: Icons.verified_user_outlined,
          selectedIcon: Icons.verified_user_rounded,
        ),
        ShellDestination(
          label: 'Desvíos',
          icon: Icons.u_turn_right_outlined,
          selectedIcon: Icons.u_turn_right_rounded,
        ),
      ],
      selectedIndex: _selectedIndex,
      onDestinationSelected: (int i) => setState(() => _selectedIndex = i),
      perfil: (bool isWide) => PerfilChoferHeader(isWide: isWide),
      actions: <Widget>[
        const NotificacionesChoferButton(),
        const SettingsButton(),
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Cerrar sesión',
          onPressed: () => cerrarSesionChofer(context, ref),
        ),
      ],
      body: KeyedSubtree(
        key: ValueKey<int>(_selectedIndex),
        child: RefreshIndicator(
          onRefresh: () => switch (_selectedIndex) {
            2 => ref.refresh(licenciaChoferProvider.future),
            3 => ref.refresh(desviosChoferProvider.future),
            _ => ref.refresh(rutaActivaProvider.future),
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppTheme.anchoContenidoChofer,
                ),
                child: switch (_selectedIndex) {
                  0 => const MiRutaSection(),
                  1 => const RecoleccionSection(),
                  2 => const MiLicenciaSection(),
                  _ => const DesviosChoferSection(),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
