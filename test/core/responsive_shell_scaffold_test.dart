import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/theme/app_theme.dart';
import 'package:logistica_camion_front_end/core/widgets/responsive_shell_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(SharedPreferences prefs) => ProviderScope(
  overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    home: ResponsiveShellScaffold(
      title: 'Título',
      subtitle: 'Sub',
      destinations: const <ShellDestination>[
        ShellDestination(
          label: 'Uno',
          icon: Icons.map,
          selectedIcon: Icons.map,
        ),
        ShellDestination(
          label: 'Dos',
          icon: Icons.add,
          selectedIcon: Icons.add,
        ),
      ],
      selectedIndex: 0,
      onDestinationSelected: (_) {},
      body: const Text('contenido'),
    ),
  ),
);

void main() {
  testWidgets('en pantallas anchas muestra el menú lateral', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(_app(await SharedPreferences.getInstance()));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('en celular usa la barra inferior y no un menú lateral', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(_app(await SharedPreferences.getInstance()));

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationDrawer), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Dos'), findsOneWidget);
  });
}
