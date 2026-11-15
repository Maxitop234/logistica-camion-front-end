import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/theme/app_theme.dart';
import 'package:logistica_camion_front_end/core/theme/eco_colors.dart';
import 'package:logistica_camion_front_end/core/theme/theme_mode_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/pump_app.dart';

/// Razón de contraste WCAG entre dos colores.
double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final claro = la > lb ? la : lb;
  final oscuro = la > lb ? lb : la;
  return (claro + 0.05) / (oscuro + 0.05);
}

void main() {
  group('contraste de texto (mínimo 4.5:1)', () {
    for (final tema in <String, ThemeData>{
      'claro': AppTheme.lightTheme,
      'oscuro': AppTheme.darkTheme,
    }.entries) {
      test('tema ${tema.key}', () {
        final s = tema.value.colorScheme;
        final eco = tema.value.extension<EcoColors>()!;
        // (texto, fondo) que se usan realmente en las pantallas.
        final pares = <String, (Color, Color)>{
          'onSurface/surface': (s.onSurface, s.surface),
          'onSurface/tarjeta': (s.onSurface, s.surfaceContainerLow),
          'onSurface/campo': (s.onSurface, s.surfaceContainerHighest),
          'onSurfaceVariant/tarjeta': (
            s.onSurfaceVariant,
            s.surfaceContainerLow,
          ),
          'onSurface/fondo arriba': (s.onSurface, eco.fondoSuperior),
          'onSurface/fondo abajo': (s.onSurface, eco.fondoInferior),
          'onSurfaceVariant/fondo abajo': (
            s.onSurfaceVariant,
            eco.fondoInferior,
          ),
          'primary/fondo abajo': (s.primary, eco.fondoInferior),
          'primary/tarjeta': (s.primary, s.surfaceContainerLow),
          'onPrimary/primary': (s.onPrimary, s.primary),
          'onPrimaryContainer/primaryContainer': (
            s.onPrimaryContainer,
            s.primaryContainer,
          ),
          'onSecondaryContainer/secondaryContainer': (
            s.onSecondaryContainer,
            s.secondaryContainer,
          ),
          'onSurface/barra de navegación': (s.onSurface, s.surfaceContainer),
          'onError/error': (s.onError, s.error),
          'error/tarjeta': (s.error, s.surfaceContainerLow),
          'error/fondo abajo': (s.error, eco.fondoInferior),
          'onHero/heroInicio': (eco.onHero, eco.heroInicio),
          'onHero/heroFin': (eco.onHero, eco.heroFin),
          'onHeroSuave/heroInicio': (eco.onHeroSuave, eco.heroInicio),
          'onHeroSuave/heroFin': (eco.onHeroSuave, eco.heroFin),
          'onExito/exitoContenedor': (
            eco.onExitoContenedor,
            eco.exitoContenedor,
          ),
          'onPendiente/pendienteContenedor': (
            eco.onPendienteContenedor,
            eco.pendienteContenedor,
          ),
          'exito/tarjeta': (eco.exito, s.surfaceContainerLow),
        };
        for (final par in pares.entries) {
          expect(
            _contraste(par.value.$1, par.value.$2),
            greaterThanOrEqualTo(4.5),
            reason: par.key,
          );
        }
      });
    }
  });

  test('el modo claro no usa blanco puro en el fondo', () {
    final eco = AppTheme.lightTheme.extension<EcoColors>()!;
    expect(eco.fondoSuperior, isNot(const Color(0xFFFFFFFF)));
    expect(eco.fondoSuperior, isNot(eco.fondoInferior));
  });

  group('modo de tema', () {
    test('sin valor guardado sigue al sistema', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), ThemeMode.system);
    });

    test('guarda la elección y se restaura al reabrir', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
      expect(prefs.getString(themeModePrefsKey), 'dark');

      final reabierto = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(reabierto.dispose);
      expect(reabierto.read(themeModeProvider), ThemeMode.dark);
    });

    testWidgets(
      'se aplica desde el primer cuadro y se cambia en Configuración',
      (tester) async {
        await pumpApp(
          tester,
          client: MockClient((_) async => loginOk('chofer')),
          prefs: <String, Object>{
            'theme_mode': 'dark',
            'auth_token': '1|abc',
            'auth_role': 'chofer',
            'auth_email': 'chofer@ecoruta.test',
          },
          size: const Size(400, 800),
        );

        Brightness actual() =>
            Theme.of(tester.element(find.byType(Scaffold).first)).brightness;
        expect(actual(), Brightness.dark);

        await tester.tap(find.byTooltip('Configuración'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Claro'));
        await tester.pumpAndSettle();

        expect(actual(), Brightness.light);
      },
    );
  });
}
