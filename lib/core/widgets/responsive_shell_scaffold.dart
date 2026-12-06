import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../zoom/eco_scale.dart';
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
class ResponsiveShellScaffold extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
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
                  labelBehavior:
                      etiquetasCabenEnBarra(
                        context,
                        etiquetas: <String>[
                          for (final ShellDestination d in destinations)
                            d.label,
                        ],
                        ancho: constraints.maxWidth,
                      )
                      ? NavigationDestinationLabelBehavior.alwaysShow
                      : NavigationDestinationLabelBehavior.alwaysHide,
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
                ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: EcoFadeSwitcher(child: body),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Panel lateral redondeado con el menú.
class _MenuPanel extends StatelessWidget {
  const _MenuPanel({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<ShellDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  static const double _ancho = 256;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 0, 16),
      child: SizedBox(
        width: _ancho,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
            child: NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              extended: true,
              // Con la ventana baja el menú se desplaza en vez de cortarse.
              scrollable: true,
              minExtendedWidth: _ancho,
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
      ),
    );
  }
}

/// Si la etiqueta más larga cabe entera (en una línea) en el ancho que le
/// toca a cada destino de la barra inferior. Si no cabe, la barra muestra
/// solo íconos: la etiqueta sigue como tooltip y para lectores de pantalla,
/// y el título de la sección se ve en el contenido. Así no se parten palabras
/// («Camion-es») en celulares angostos con muchas secciones.
bool etiquetasCabenEnBarra(
  BuildContext context, {
  required List<String> etiquetas,
  required double ancho,
}) {
  if (etiquetas.isEmpty) {
    return true;
  }
  final tema = Theme.of(context);
  final estilo =
      tema.navigationBarTheme.labelTextStyle?.resolve(<WidgetState>{}) ??
      tema.textTheme.labelMedium ??
      const TextStyle(fontSize: 14);
  // Margen a cada lado del texto dentro de su destino.
  const margen = 8.0;
  final disponible = ancho / etiquetas.length - 2 * margen;
  final escala = MediaQuery.textScalerOf(context);
  for (final String etiqueta in etiquetas) {
    final medida = TextPainter(
      text: TextSpan(text: etiqueta, style: estilo),
      textDirection: TextDirection.ltr,
      textScaler: escala,
      maxLines: 1,
    )..layout();
    final cabe = medida.width <= disponible;
    medida.dispose();
    if (!cabe) {
      return false;
    }
  }
  return true;
}
