import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/theme/theme_mode_notifier.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../../core/zoom/zoomed_view.dart';
import '../../actualizaciones/presentation/seccion_acerca_de.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/domain/auth_session.dart';
import '../../driver/application/ubicacion_prueba_notifier.dart';
import '../../driver/presentation/permiso_notificaciones_dialogo.dart';
import 'seccion_seguridad.dart';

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

/// Configuración de la app: tema (Claro / Oscuro / Sistema) y, exclusivamente
/// en modo demostración (`APP_DEMO_MODE=true`) para choferes, «Ubicación de
/// prueba».
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modo = ref.watch(themeModeProvider);
    final session = ref.watch(authProvider);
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    const SizedBox(height: 20),
                    const SeccionSeguridad(),
                    if (session?.role == UserRole.chofer)
                      const SeccionNotificaciones(),
                    if (session?.role == UserRole.chofer)
                      const SeccionAcercaDe(),
                    if (AppConfig.demoMode &&
                        session?.role == UserRole.chofer) ...<Widget>[
                      const SizedBox(height: 20),
                      const _SeccionUbicacionPrueba(),
                    ],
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

/// Opción «Ubicación de prueba» compilada y visible únicamente cuando
/// `AppConfig.demoMode == true` y el usuario es chofer.
class _SeccionUbicacionPrueba extends ConsumerWidget {
  const _SeccionUbicacionPrueba();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(ubicacionPruebaProvider);
    final notifier = ref.read(ubicacionPruebaProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final textos = Theme.of(context).textTheme;
    final usaMapa = estado.modo == ModoUbicacionPrueba.puntoMapa;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.my_location_rounded, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ubicación de prueba',
                  style: textos.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Elige si deseas transmitir tu GPS real o fijar un punto en el '
            'mapa de Temuco.',
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (!usaMapa)
                FilledButton.tonalIcon(
                  onPressed: () =>
                      notifier.seleccionarModo(ModoUbicacionPrueba.gpsReal),
                  icon: const Icon(Icons.gps_fixed_rounded),
                  label: const Text('Usar GPS real'),
                )
              else
                OutlinedButton.icon(
                  onPressed: () =>
                      notifier.seleccionarModo(ModoUbicacionPrueba.gpsReal),
                  icon: const Icon(Icons.gps_fixed_rounded),
                  label: const Text('Usar GPS real'),
                ),
              if (usaMapa)
                FilledButton.tonalIcon(
                  onPressed: () =>
                      notifier.seleccionarModo(ModoUbicacionPrueba.puntoMapa),
                  icon: const Icon(Icons.pin_drop_outlined),
                  label: const Text('Elegir punto en el mapa'),
                )
              else
                OutlinedButton.icon(
                  onPressed: () =>
                      notifier.seleccionarModo(ModoUbicacionPrueba.puntoMapa),
                  icon: const Icon(Icons.pin_drop_outlined),
                  label: const Text('Elegir punto en el mapa'),
                ),
            ],
          ),
          if (usaMapa) ...<Widget>[
            const SizedBox(height: 14),
            Text(
              'Toca cualquier punto del mapa para actualizar tu ubicación '
              'en ruta:',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 260,
              child: EcoMap(
                semanticLabel: 'Mapa para elegir ubicación de prueba',
                permitirPantallaCompleta: false,
                onMapTap: notifier.fijarPunto,
                marcadores: <MapaMarcador>[
                  MapaMarcador(
                    posicion: estado.punto,
                    descripcion: 'Ubicación de prueba seleccionada',
                    fondo: eco.pendienteContenedor,
                    texto: eco.onPendienteContenedor,
                    borde: eco.pendiente,
                    icono: Icons.local_shipping_rounded,
                    destacado: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: eco.pendienteContenedor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Punto elegido: ${estado.punto.latitud.toStringAsFixed(5)}, '
                '${estado.punto.longitud.toStringAsFixed(5)} · Se enviará como '
                'tu posición.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: eco.onPendienteContenedor,
                ),
              ),
            ),
          ],
        ],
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
