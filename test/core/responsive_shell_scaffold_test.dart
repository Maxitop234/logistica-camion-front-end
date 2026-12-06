import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/theme/app_theme.dart';
import 'package:logistica_camion_front_end/core/widgets/responsive_shell_scaffold.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<ShellDestination> _dosSecciones = <ShellDestination>[
  ShellDestination(label: 'Uno', icon: Icons.map, selectedIcon: Icons.map),
  ShellDestination(label: 'Dos', icon: Icons.add, selectedIcon: Icons.add),
];

/// Las ocho secciones del administrador (sin la de administradores).
final List<ShellDestination> _ochoSecciones = <ShellDestination>[
  for (final String s in <String>[
    'Mapa',
    'Rutas',
    'Analítica',
    'Camiones',
    'Choferes',
    'Sensores',
    'Reportes',
    'Admins',
  ])
    ShellDestination(label: s, icon: Icons.map, selectedIcon: Icons.map),
];

Widget _app(
  SharedPreferences prefs, {
  List<ShellDestination> destinations = _dosSecciones,
}) => ProviderScope(
  overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    home: ResponsiveShellScaffold(
      title: 'Título',
      subtitle: 'Sub',
      destinations: destinations,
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

  testWidgets(
    'en celular angosto con muchas secciones muestra solo íconos en vez de '
    'partir las palabras',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      addTearDown(() => tester.binding.setSurfaceSize(null));

      NavigationDestinationLabelBehavior? comportamiento() => tester
          .widget<NavigationBar>(find.byType(NavigationBar))
          .labelBehavior;

      await tester.binding.setSurfaceSize(const Size(375, 812));
      await tester.pumpWidget(_app(prefs, destinations: _ochoSecciones));
      expect(comportamiento(), NavigationDestinationLabelBehavior.alwaysHide);
      // La etiqueta sigue disponible como tooltip.
      expect(find.byTooltip('Camiones'), findsOneWidget);

      // Con pocas secciones las etiquetas caben y se muestran. (El caso de
      // ocho secciones a 800 px depende de la fuente real; la de pruebas
      // tiene letras cuadradas, más anchas que Roboto.)
      await tester.binding.setSurfaceSize(const Size(400, 800));
      await tester.pumpWidget(_app(prefs));
      await tester.pumpAndSettle();
      expect(comportamiento(), NavigationDestinationLabelBehavior.alwaysShow);
    },
  );
}
