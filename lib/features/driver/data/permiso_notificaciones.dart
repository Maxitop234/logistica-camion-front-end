import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Permiso para mostrar notificaciones (el aviso de GPS activo en ruta).
///
/// Ambos métodos devuelven `null` donde el permiso no aplica (web, escritorio).
abstract interface class PermisoNotificaciones {
  /// Whether las notificaciones de la app están activadas.
  Future<bool?> activas();

  /// Pide el permiso al sistema (Android 13 o superior) y dice si quedó dado.
  Future<bool?> solicitar();
}

/// Implementación sobre el canal nativo de `MainActivity`.
class PermisoNotificacionesNativo implements PermisoNotificaciones {
  /// Crea el acceso al canal nativo.
  const PermisoNotificacionesNativo();

  static const MethodChannel _canal = MethodChannel('ecoruta/notificaciones');

  @override
  Future<bool?> activas() => _invocar('activas');

  @override
  Future<bool?> solicitar() => _invocar('solicitar');

  Future<bool?> _invocar(String metodo) async {
    try {
      return await _canal.invokeMethod<bool>(metodo);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

/// Permiso de notificaciones; los tests lo reemplazan.
final permisoNotificacionesProvider = Provider<PermisoNotificaciones>(
  (Ref ref) => const PermisoNotificacionesNativo(),
);
