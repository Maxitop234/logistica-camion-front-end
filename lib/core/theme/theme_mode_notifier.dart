import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

/// Clave de SharedPreferences donde se guarda el modo de tema elegido.
const String themeModePrefsKey = 'theme_mode';

/// Modo de tema de la app (claro, oscuro o según el sistema).
///
/// Lee SharedPreferences de forma síncrona (la instancia se carga en `main()`
/// antes de `runApp`), por lo que el tema correcto se aplica desde el primer
/// cuadro. Si no hay valor guardado se sigue al sistema.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final guardado = ref
        .read(sharedPreferencesProvider)
        .getString(themeModePrefsKey);
    return ThemeMode.values.asNameMap()[guardado] ?? ThemeMode.system;
  }

  /// Cambia el modo al instante y lo guarda para la próxima apertura.
  Future<void> setMode(ThemeMode modo) async {
    state = modo;
    await ref
        .read(sharedPreferencesProvider)
        .setString(themeModePrefsKey, modo.name);
  }
}
