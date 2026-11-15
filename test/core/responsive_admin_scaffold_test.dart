import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/responsive_admin_scaffold.dart';

Widget _app() => MaterialApp(
  home: ResponsiveAdminScaffold(
    title: 'Título',
    subtitle: 'Sub',
    destinations: const <AdminDestination>[
      AdminDestination(label: 'Uno', icon: Icons.map, selectedIcon: Icons.map),
      AdminDestination(label: 'Dos', icon: Icons.add, selectedIcon: Icons.add),
    ],
    selectedIndex: 0,
    onDestinationSelected: (_) {},
    body: const Text('contenido'),
  ),
);

void main() {
  testWidgets('en escritorio muestra el menú lateral fijo', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationDrawer), findsNothing);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
  });

  testWidgets('en móvil usa un drawer', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app());
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationDrawer), findsOneWidget);
    expect(find.text('Dos'), findsOneWidget);
  });
}
