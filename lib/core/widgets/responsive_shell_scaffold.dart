import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';
import '../zoom/eco_overlays.dart';
import '../zoom/eco_scale.dart';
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
    this.perfil,
    this.compactTitle,
    this.contentMinSize = contentMinLogicalSize,
  });

  final String title;
  final String subtitle;
  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  /// Contenido de la sección activa. Debe tener una `key` distinta por
  /// sección para que el fundido se dispare.
  final Widget body;
  final List<Widget> actions;

  /// Título más corto para celular (si no se da, se usa [title]).
  final String? compactTitle;

  /// Sección opcional de perfil a la izquierda de [actions] (p. ej. el
  /// nombre del usuario). Recibe si el diseño es ancho para adaptarse.
  final Widget Function(bool isWide)? perfil;

  /// Tamaño lógico mínimo que necesita el contenido; limita cuánto se puede
  /// agrandar con el zoom. Una vista con contenido más ancho lo sube.
  final Size contentMinSize;

  /// Alto de la franja con los botones de zoom del contenido.
  static const double _zoomBarHeight = 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = isWideLayout(context, constraints.maxWidth);

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: isWide ? 80 : 68,
            titleSpacing: 16,
            title: Row(
              children: <Widget>[
                EcoLogo(size: isWide ? 52 : 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      // En celular el título puede ocupar dos líneas y no se
                      // muestra el subtítulo, para que nada quede cortado.
                      Text(
                        isWide ? title : (compactTitle ?? title),
                        // AppBar limita el título a 1 línea por defecto.
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (isWide ? textos.titleLarge : textos.titleSmall)
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      if (isWide)
                        Text(
                          subtitle,
                          style: textos.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            // En pantallas anchas los íconos de la cabecera son más grandes.
            actions: <Widget>[
              if (perfil != null) ...<Widget>[
                perfil!(isWide),
                SizedBox(width: isWide ? 12 : 4),
              ],
              ...actions.map(
                (Widget a) => isWide
                    ? IconButtonTheme(
                        data: IconButtonThemeData(
                          style: IconButton.styleFrom(
                            iconSize: 28,
                            minimumSize: const Size(56, 56),
                          ),
                        ),
                        child: a,
                      )
                    : a,
              ),
              const SizedBox(width: 8),
            ],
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

  static const double _controlsHeight = 56;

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
                        scale: zoom / 100,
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
              // Lo que se abre desde aquí (diálogos, avisos, tooltips) usa
              // el mismo zoom.
              child: EcoZoomScope(
                zoom: zoom,
                child: ecoZoomedTooltips(
                  context,
                  zoom,
                  ZoomedView(scale: zoom / 100, child: child),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
