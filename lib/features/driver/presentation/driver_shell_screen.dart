import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/application/auth_notifier.dart';

/// Vista base (Shell) para el rol `chofer`.
/// Muestra Ruta Diaria Activa, Indicador de Estado GPS y Lista de Registro
/// de Recolección Offline, con cierre de sesión.
class DriverShellScreen extends ConsumerWidget {
  const DriverShellScreen({super.key});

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
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.operationsSlateBlue,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'App Chofer en Terreno · EcoRuta Temuco',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Camión asignado: TRK-04 · Operación Offline-First',
              style: TextStyle(fontSize: 12, color: Color(0xFFD6E4F0)),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const _GpsAndOfflineBanner(),
                  const SizedBox(height: 16),
                  const _ActiveDailyRouteCard(),
                  const SizedBox(height: 20),
                  Text(
                    'Registro de Recolección en Terreno (Sin Conexión)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkSurfaceAccent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Al marcar un punto como recolectado (estado vacío), el evento se almacena inmediatamente en la base local y se sincroniza al recuperar señal.',
                    style: TextStyle(fontSize: 13.5, color: Color(0xFF44564C)),
                  ),
                  const SizedBox(height: 12),
                  ..._sampleStops.map(
                    (_StopPointPreview stop) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _StopCheckInCard(stop: stop),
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

class _GpsAndOfflineBanner extends StatelessWidget {
  const _GpsAndOfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppTheme.operationsSlateBlue, Color(0xFF2B6CB0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.satellite_alt_rounded, color: Colors.white, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Estado GPS: Transmisión Activa (12–15 s)',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Coordenadas actuales: Temuco / Padre Las Casas (-38.7359, -72.5904)',
                      style: TextStyle(
                        color: Color(0xFFD6E4F0),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.storage_rounded, color: Colors.white, size: 15),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Cola Offline Drift Lista',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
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

class _ActiveDailyRouteCard extends StatelessWidget {
  const _ActiveDailyRouteCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD6E4F0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.route_rounded,
                    color: AppTheme.operationsSlateBlue,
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
                      const Text(
                        'Jornada Matutina · Solo puntos con llenado ALTO y LLENO',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF4F6257),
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
                Chip(
                  avatar: Icon(
                    Icons.pin_drop_outlined,
                    size: 16,
                    color: AppTheme.operationsSlateBlue,
                  ),
                  label: Text('Paradas Asignadas: 3'),
                ),
                Chip(
                  avatar: Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: AppTheme.primaryForestGreen,
                  ),
                  label: Text('Completadas: 1 / 3'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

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

class _StopCheckInCard extends StatelessWidget {
  const _StopCheckInCard({required this.stop});

  final _StopPointPreview stop;

  @override
  Widget build(BuildContext context) {
    final badgeColor = stop.isCollected
        ? AppTheme.secondaryEcoLeafGreen
        : AppTheme.operationsSlateBlue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: <Widget>[
            Icon(
              stop.isCollected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: badgeColor,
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
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF52665A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                stop.fillLevel,
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
