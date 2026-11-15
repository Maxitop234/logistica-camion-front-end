import 'package:flutter/material.dart';

import 'zoomed_view.dart';

/// Ancho real (px) desde el que la app usa el diseño de pantalla ancha
/// (web/escritorio): menú lateral, zoom y tamaño base mayor.
const double wideBreakpoint = 850;

/// Escala base en pantallas anchas: aunque el zoom esté al 100 %, todo se ve
/// un 15 % más grande, para que sea cómodo de leer (también para personas
/// mayores) sin exagerar. En celular vale 1.
const double wideBaseScale = 1.15;

/// En pantallas muy anchas (>= [largeBreakpoint] px, p. ej. Full HD) la base
/// sube a 25 %, porque ahí lo mismo se ve más pequeño.
const double largeBaseScale = 1.25;
const double largeBreakpoint = 1500;

/// Escala base para un ancho real de [width] px.
double baseScaleFor(double width) {
  if (width >= largeBreakpoint) {
    return largeBaseScale;
  }
  return width >= wideBreakpoint ? wideBaseScale : 1.0;
}

/// Escala base vigente (1 en celular, [wideBaseScale] en pantallas anchas).
/// La coloca [EcoRootScale] sobre todo el contenido de la app.
class EcoBaseScale extends InheritedWidget {
  const EcoBaseScale({super.key, required this.base, required super.child});

  final double base;

  /// Escala base de [context]; 1 si no hay [EcoRootScale] arriba.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EcoBaseScale>()?.base ?? 1;

  @override
  bool updateShouldNotify(EcoBaseScale old) => old.base != base;
}

/// Si el diseño de pantalla ancha aplica para un ancho lógico [logicalWidth]
/// (el que reportan `LayoutBuilder` y `MediaQuery` dentro de la app, que ya
/// está dividido por la escala base).
bool isWideLayout(BuildContext context, double logicalWidth) =>
    logicalWidth * EcoBaseScale.of(context) >= wideBreakpoint;

/// Aplica la escala base a toda la app (páginas, diálogos, listas
/// desplegables, avisos, tooltips): se coloca en `MaterialApp.builder`.
///
/// Siempre envuelve con [ZoomedView] (con escala 1 en celular) para que la
/// estructura no cambie y la app no se vuelva a montar al cruzar
/// [wideBreakpoint].
class EcoRootScale extends StatelessWidget {
  const EcoRootScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Se decide con el ancho real que recibe (LayoutBuilder), igual que el
    // resto de la app.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final base = baseScaleFor(constraints.maxWidth);
        return EcoBaseScale(
          base: base,
          child: ZoomedView(scale: base, child: child),
        );
      },
    );
  }
}

/// Zoom (%) del área de contenido, visible para lo que se abre desde ella.
/// Los diálogos y avisos (que viven fuera del área de contenido) lo leen
/// para usar la misma escala (ver `eco_overlays.dart`).
class EcoZoomScope extends InheritedWidget {
  const EcoZoomScope({super.key, required this.zoom, required super.child});

  /// Zoom del contenido en % (100 = normal).
  final int zoom;

  /// Zoom de [context]; 100 si no está dentro de un área con zoom.
  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EcoZoomScope>()?.zoom ?? 100;

  @override
  bool updateShouldNotify(EcoZoomScope old) => old.zoom != zoom;
}
