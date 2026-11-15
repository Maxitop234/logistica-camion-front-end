import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/responsive_shell_scaffold.dart';
import '../../auth/application/auth_notifier.dart';
import '../../settings/presentation/settings_screen.dart';

/// Vista base (Shell) para el rol `chofer`.
/// Dos secciones: "Mi ruta" (estado GPS y Ruta Diaria Activa) y "Recolección"
/// (lista de registro de recolección offline), con configuración y cierre de
/// sesión en la cabecera.
class DriverShellScreen extends ConsumerStatefulWidget {
  const DriverShellScreen({super.key});

  @override
  ConsumerState<DriverShellScreen> createState() => _DriverShellScreenState();
}

class _DriverShellScreenState extends ConsumerState<DriverShellScreen> {
  int _selectedIndex = 0;

  static const List<_StopPointPreview> _sampleStops = <_StopPointPreview>[
    _StopPointPreview(
      code: 'PT-104',
      name: 'Punto Limpio Av. Alemania · Sector Poniente',
      fillLevel: 'LLENO',
      status: 'Pendiente de recolección',
      isCollected: false,
    ),
    _StopPointPreview(
      code: 'PT-112',
      name: 'Contenedor Reciclaje Feria Pinto · Sector Centro',
      fillLevel: 'ALTO',
      status: 'Pendiente de recolección',
      isCollected: false,
    ),
    _StopPointPreview(
      code: 'PT-089',
      name: 'Punto Verde Villa Los Ríos · Padre Las Casas',
      fillLevel: 'VACÍO',
      status: 'Recolectado (En cola local Drift)',
      isCollected: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsiveShellScaffold(
      title: 'App Chofer en Terreno · EcoRuta Temuco',
      subtitle: 'Camión asignado: TRK-04 · Operación Offline-First',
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
      ],
      selectedIndex: _selectedIndex,
      onDestinationSelected: (int i) => setState(() => _selectedIndex = i),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: _selectedIndex == 0
                  ? const _MyRouteSection()
                  : _CollectionSection(stops: _sampleStops),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sección "Mi ruta": estado GPS/offline y tarjeta de la ruta activa.
class _MyRouteSection extends StatelessWidget {
  const _MyRouteSection();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        EcoHeroBanner(
          icon: Icons.satellite_alt_rounded,
          title: 'Estado GPS: Transmisión Activa (12–15 s)',
          subtitle: 'Coordenadas actuales: Temuco / Padre Las Casas (-38.7359, -72.5904)',
        ),
        SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: EcoInfoChip(
            icon: Icons.storage_rounded,
            label: 'Cola Offline Drift Lista',
          ),
        ),
        SizedBox(height: 16),
        _ActiveDailyRouteCard(),
      ],
    );
  }
}

/// Sección "Recolección": explicación y lista de paradas.
class _CollectionSection extends StatelessWidget {
  const _CollectionSection({required this.stops});

  final List<_StopPointPreview> stops;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Registro de Recolección en Terreno (Sin Conexión)',
          style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Al marcar un punto como recolectado (estado vacío), el evento se almacena inmediatamente en la base local y se sincroniza al recuperar señal.',
          style: textos.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final _StopPointPreview stop in stops)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StopCheckInCard(stop: stop),
          ),
      ],
    );
  }
}

/// Tarjeta de la ruta diaria activa con sus contadores.
class _ActiveDailyRouteCard extends StatelessWidget {
  const _ActiveDailyRouteCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.route_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ruta Diaria Activa · Sector Temuco Poniente - Centro',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jornada Matutina · Solo puntos con llenado ALTO y LLENO',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              EcoInfoChip(
                icon: Icons.pin_drop_outlined,
                label: 'Paradas Asignadas: 3',
              ),
              EcoInfoChip(
                icon: Icons.check_circle_outline,
                label: 'Completadas: 1 / 3',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Datos de ejemplo de una parada (hasta que exista la ruta real del backend).
class _StopPointPreview {
  const _StopPointPreview({
    required this.code,
    required this.name,
    required this.fillLevel,
    required this.status,
    required this.isCollected,
  });

  final String code;
  final String name;
  final String fillLevel;
  final String status;
  final bool isCollected;
}

/// Tarjeta de una parada: ícono de estado, nombre, estado y nivel de llenado.
class _StopCheckInCard extends StatelessWidget {
  const _StopCheckInCard({required this.stop});

  final _StopPointPreview stop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return EcoCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: <Widget>[
          Icon(
            stop.isCollected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: stop.isCollected ? context.eco.exito : scheme.primary,
            size: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${stop.code} · ${stop.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stop.status,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          EcoStatusBadge(label: stop.fillLevel, ok: stop.isCollected),
        ],
      ),
    );
  }
}
