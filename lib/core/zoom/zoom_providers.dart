import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'zoom_levels.dart';

/// Claves de SharedPreferences de las dos escalas independientes.
const String menuZoomPrefsKey = 'zoom_menu';
const String contentZoomPrefsKey = 'zoom_contenido';

/// Zoom (%) del menú lateral. Se recuerda entre aperturas.
final menuZoomProvider = NotifierProvider<ZoomNotifier, int>(
  () => ZoomNotifier(menuZoomPrefsKey),
);

/// Zoom (%) del área de contenido. Se recuerda entre aperturas.
final contentZoomProvider = NotifierProvider<ZoomNotifier, int>(
  () => ZoomNotifier(contentZoomPrefsKey),
);

/// Nivel de zoom guardado en SharedPreferences bajo [prefsKey]. Solo cambia
/// cuando el usuario pulsa los botones; nunca es automático.
class ZoomNotifier extends Notifier<int> {
  ZoomNotifier(this.prefsKey);

  final String prefsKey;

  @override
  int build() => normalizeZoom(
    ref.read(sharedPreferencesProvider).getInt(prefsKey) ?? zoomDefault,
  );

  Future<void> _set(int percent) async {
    state = normalizeZoom(percent);
    await ref.read(sharedPreferencesProvider).setInt(prefsKey, state);
  }

  Future<void> increase() => _set(zoomIn(state));

  Future<void> decrease() => _set(zoomOut(state));

  Future<void> reset() => _set(zoomDefault);
}
