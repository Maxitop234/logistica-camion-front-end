import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Configuración única de todos los mapas: proveedor de teselas y área visible.
/// Se sobreescribe con `--dart-define`; los valores por defecto sirven para la
/// demo (OpenStreetMap). En producción se debe usar un proveedor de teselas
/// propio de la empresa (ver `docs/DESPLIEGUE.md`).
class MapaConfig {
  const MapaConfig._();

  /// Plantilla de URL de teselas (`{z}/{x}/{y}`; admite `{s}` y `{r}`).
  static const String tilesUrl = String.fromEnvironment(
    'MAP_TILES_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Teselas para el tema oscuro. Vacío: se usa [tilesUrl] con un filtro oscuro.
  static const String tilesUrlOscuro = String.fromEnvironment(
    'MAP_TILES_URL_DARK',
  );

  /// Atribución visible en el mapa, exigida por el proveedor de teselas.
  static const String atribucion = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: '© OpenStreetMap contributors',
  );

  /// Identificador de la app que se envía como user-agent a los servidores de
  /// teselas (la política de OSM lo exige).
  static const String userAgentPackage = String.fromEnvironment(
    'MAP_USER_AGENT_PACKAGE',
    defaultValue: 'cl.terranova.ecoruta',
  );

  /// Área navegable `sur,oeste,norte,este` en grados. Por defecto Temuco,
  /// Padre Las Casas y Labranza, con margen para la Planta Terranova y los
  /// accesos. El límite oeste coincide con la zona de operación del back-end
  /// (`ZONA_LONGITUD_MIN`).
  static const String _limitesTexto = String.fromEnvironment(
    'MAP_BOUNDS',
    defaultValue: '-38.84,-72.85,-38.67,-72.47',
  );

  /// Zoom mínimo: impide alejarse a ver todo el país.
  static const int zoomMinimoConfigurado = int.fromEnvironment(
    'MAP_MIN_ZOOM',
    defaultValue: 11,
  );

  static const double zoomMaximo = 18.0;

  /// Zoom mínimo efectivo.
  static double get zoomMinimo => zoomMinimoConfigurado.toDouble();

  static final LatLngBounds _limitesPorDefecto = LatLngBounds(
    const LatLng(-38.84, -72.85),
    const LatLng(-38.67, -72.47),
  );

  /// Límites del área navegable (los de por defecto si `MAP_BOUNDS` es inválido).
  static LatLngBounds get limites => parsearLimites(_limitesTexto);

  /// Restricción de cámara compartida: el centro de la vista no sale de
  /// [limites]. Se usa `containCenter` y no `contain`, porque este último
  /// rechaza todo movimiento cuando la ventana es más grande que el área.
  static CameraConstraint get restriccion =>
      CameraConstraint.containCenter(bounds: limites);

  /// Interpreta `sur,oeste,norte,este`; devuelve los límites por defecto si el
  /// texto es inválido, está fuera de rango o invierte los extremos.
  static LatLngBounds parsearLimites(String texto) {
    final partes = texto
        .split(',')
        .map((String p) => double.tryParse(p.trim()))
        .toList();
    if (partes.length != 4 || partes.contains(null)) {
      return _limitesPorDefecto;
    }
    final [double sur, double oeste, double norte, double este] = <double>[
      for (final double? p in partes) p!,
    ];
    final valido =
        sur < norte &&
        oeste < este &&
        sur >= -90 &&
        norte <= 90 &&
        oeste >= -180 &&
        este <= 180;
    return valido
        ? LatLngBounds(LatLng(sur, oeste), LatLng(norte, este))
        : _limitesPorDefecto;
  }
}
