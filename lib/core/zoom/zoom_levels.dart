/// Reglas puras del zoom (solo web y escritorio): niveles y límites, sin
/// depender de widgets. Los niveles son porcentajes enteros.
library;

import 'dart:math' as math;
import 'dart:ui' show Size;

/// Zoom normal.
const int zoomDefault = 100;

/// Rango y paso del zoom (en %).
const int zoomMin = 80;
const int zoomMax = 160;
const int zoomStep = 10;

/// Ancho lógico del menú lateral al 100 %.
const double menuBaseWidth = 256;

/// El menú nunca ocupa más de esta parte del ancho de la ventana.
const double menuMaxWidthFraction = 0.45;

/// Alto lógico que ocupa cada opción del menú lateral (extendido) y el
/// espacio fijo de relleno arriba y abajo.
const double menuItemHeight = 56;
const double menuVerticalPadding = 24;

/// Tamaño lógico mínimo que debe tener el área de contenido para que
/// cualquier vista se vea completa. El ancho es el de un celular pequeño
/// (360 px): los tests visuales garantizan que las vistas no se desbordan a
/// ese ancho, así que mientras el espacio lógico sea >= 360 px de ancho no
/// habrá desborde horizontal ni texto cortado. El alto cubre cabecera y una
/// lista con al menos unas filas visibles.
const Size contentMinLogicalSize = Size(360, 320);

/// [percent] dentro del rango y en pasos de [zoomStep].
int normalizeZoom(int percent) {
  final clamped = percent.clamp(zoomMin, zoomMax);
  return zoomMin + ((clamped - zoomMin) / zoomStep).round() * zoomStep;
}

int zoomIn(int percent) => normalizeZoom(percent + zoomStep);

int zoomOut(int percent) => normalizeZoom(percent - zoomStep);

/// Si el contenido cabe al [zoom] % en un área real de [available]: el
/// espacio lógico (área / zoom) debe ser al menos [min].
bool contentFits(int zoom, Size available, {Size min = contentMinLogicalSize}) {
  final factor = zoom / 100;
  return available.width / factor >= min.width &&
      available.height / factor >= min.height;
}

/// Si se puede subir al siguiente nivel de contenido sin que deje de caber.
bool canZoomContentIn(
  int zoom,
  Size available, {
  Size min = contentMinLogicalSize,
}) => zoom < zoomMax && contentFits(zoomIn(zoom), available, min: min);

/// Nivel con el que realmente se muestra el contenido: el guardado, o el
/// mayor que cabe si la ventana se achicó (el valor guardado no cambia).
int effectiveContentZoom(
  int stored,
  Size available, {
  Size min = contentMinLogicalSize,
}) {
  var zoom = normalizeZoom(stored);
  while (zoom > zoomMin && !contentFits(zoom, available, min: min)) {
    zoom -= zoomStep;
  }
  return zoom;
}

/// Ancho real del menú lateral al [zoom] %.
double menuWidthFor(int zoom) => menuBaseWidth * zoom / 100;

/// Si el menú con [items] opciones cabe al [zoom] %: todas las opciones
/// visibles en [availableHeight] y el ancho dentro del tope de la ventana.
bool menuFits(
  int zoom, {
  required int items,
  required double availableHeight,
  required double windowWidth,
}) {
  final needed = (items * menuItemHeight + menuVerticalPadding) * zoom / 100;
  return needed <= availableHeight &&
      menuWidthFor(zoom) <= windowWidth * menuMaxWidthFraction;
}

bool canZoomMenuIn(
  int zoom, {
  required int items,
  required double availableHeight,
  required double windowWidth,
}) =>
    zoom < zoomMax &&
    menuFits(
      zoomIn(zoom),
      items: items,
      availableHeight: availableHeight,
      windowWidth: windowWidth,
    );

/// Nivel con el que realmente se muestra el menú (ver
/// [effectiveContentZoom]).
int effectiveMenuZoom(
  int stored, {
  required int items,
  required double availableHeight,
  required double windowWidth,
}) {
  var zoom = normalizeZoom(stored);
  while (zoom > zoomMin &&
      !menuFits(
        zoom,
        items: items,
        availableHeight: availableHeight,
        windowWidth: windowWidth,
      )) {
    zoom -= zoomStep;
  }
  return math.max(zoom, zoomMin);
}
