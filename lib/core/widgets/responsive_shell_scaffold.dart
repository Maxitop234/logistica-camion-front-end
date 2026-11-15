import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import '../zoom/zoom_controls.dart';
import '../zoom/zoom_levels.dart';
import '../zoom/zoom_providers.dart';
import '../zoom/zoomed_view.dart';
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
///
/// En pantallas anchas (web/escritorio) incluye zoom con botones − / + en dos
/// escalas independientes: el menú lateral y el área de contenido (ver
/// `lib/core/zoom`). Cualquier vista que use este scaffold lo tiene sin hacer
/// nada. En celular no hay zoom ni botones.
class ResponsiveShellScaffold extends ConsumerWidget {
  const ResponsiveShellScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.actions = const <Widget>[],
    this.contentMinSize = contentMinLogicalSize,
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

  /// Tamaño lógico mínimo que necesita el contenido; limita cuánto se puede
  /// agrandar con el zoom. Una vista con contenido más ancho lo sube.
  final Size contentMinSize;

  /// Alto de la franja con los botones de zoom del contenido.
  static const double _zoomBarHeight = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                      // En celular el título puede ocupar dos líneas y no se
                      // muestra el subtítulo, para que nada quede cortado.
                      Text(
                        title,
                        // AppBar limita el título a 1 línea por defecto.
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (isWide ? textos.titleMedium : textos.titleSmall)
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (isWide)
                        Text(
                          subtitle,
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
                _MenuPanel(
                  destinations: destinations,
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  windowWidth: constraints.maxWidth,
                ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: isWide
                      ? _ZoomableContent(
                          minSize: contentMinSize,
                          child: EcoFadeSwitcher(child: body),
                        )
                      : EcoFadeSwitcher(child: body),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Panel lateral redondeado con el menú (que se puede agrandar) y, abajo, los
/// botones de zoom del menú. El ancho del panel crece con el zoom.
class _MenuPanel extends ConsumerWidget {
  const _MenuPanel({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.windowWidth,
  });

  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double windowWidth;

  static const double _controlsHeight = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final stored = ref.watch(menuZoomProvider);
    final notifier = ref.read(menuZoomProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 0, 16),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Alto real disponible para las opciones (sin la franja de botones).
          final railHeight = constraints.maxHeight - _controlsHeight;
          final zoom = effectiveMenuZoom(
            stored,
            items: destinations.length,
            availableHeight: railHeight,
            windowWidth: windowWidth,
          );
          return SizedBox(
            width: menuWidthFor(zoom),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
                child: Column(
                  children: <Widget>[
                    Expanded(
                      child: ZoomedView(
                        zoomPercent: zoom,
                        child: NavigationRail(
                          selectedIndex: selectedIndex,
                          onDestinationSelected: onDestinationSelected,
                          extended: true,
                          minExtendedWidth: menuBaseWidth,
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
                    SizedBox(
                      height: _controlsHeight,
                      child: ZoomControls(
                        target: 'menú',
                        zoom: zoom,
                        canIncrease: canZoomMenuIn(
                          zoom,
                          items: destinations.length,
                          availableHeight: railHeight,
                          windowWidth: windowWidth,
                        ),
                        onIncrease: notifier.increase,
                        onDecrease: notifier.decrease,
                        onReset: notifier.reset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Área de contenido con su franja de botones de zoom y la vista escalada.
/// El + se desactiva si el siguiente nivel haría que el contenido no cupiera;
/// se recalcula en cada cambio de tamaño de la ventana.
class _ZoomableContent extends ConsumerWidget {
  const _ZoomableContent({required this.minSize, required this.child});

  final Size minSize;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stored = ref.watch(contentZoomProvider);
    final notifier = ref.read(contentZoomProvider.notifier);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final available = Size(
          constraints.maxWidth,
          constraints.maxHeight - ResponsiveShellScaffold._zoomBarHeight,
        );
        final zoom = effectiveContentZoom(stored, available, min: minSize);
        return Column(
          children: <Widget>[
            SizedBox(
              height: ResponsiveShellScaffold._zoomBarHeight,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: ZoomControls(
                    target: 'vista',
                    zoom: zoom,
                    canIncrease: canZoomContentIn(
                      zoom,
                      available,
                      min: minSize,
                    ),
                    onIncrease: notifier.increase,
                    onDecrease: notifier.decrease,
                    onReset: notifier.reset,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ZoomedView(zoomPercent: zoom, child: child),
            ),
          ],
        );
      },
    );
  }
}
