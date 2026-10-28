import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:logistica_camion_front_end/features/admin/presentation/admin_shell_screen.dart';
import 'package:logistica_camion_front_end/features/driver/presentation/driver_shell_screen.dart';
import 'package:logistica_camion_front_end/features/landing/presentation/landing_screen.dart';
import 'package:logistica_camion_front_end/main.dart';

void main() {
  testWidgets(
    'LandingScreen muestra tarjetas de Administrador y Chofer y navega a cada vista (Desktop)',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const ProviderScope(child: EcoRutaApp()));
      await tester.pumpAndSettle();

      // Verifica el encabezado Hero, estado offline y chips estáticos.
      expect(find.byType(LandingScreen), findsOneWidget);
      expect(find.text('EcoRuta Temuco'), findsOneWidget);
      expect(
        find.text(
          'Somos Terranova · Gestión de Flota y Recolección Inteligente',
        ),
        findsOneWidget,
      );
      expect(find.text('Modo Local / Sin Conexión Activo'), findsOneWidget);
      expect(find.text('Rutas Dinámicas'), findsOneWidget);
      expect(find.text('Monitoreo GPS'), findsOneWidget);
      expect(find.text('Sensores IoT'), findsOneWidget);

      // Verifica que ambas tarjetas de selección de rol se renderizan.
      expect(find.text('Portal Administrador'), findsOneWidget);
      expect(find.text('App Chofer en Terreno'), findsOneWidget);

      // Navega hacia AdminShellScreen al pulsar la tarjeta de Administrador.
      await tester.tap(find.text('Portal Administrador'));
      await tester.pumpAndSettle();

      expect(find.byType(AdminShellScreen), findsOneWidget);
      expect(find.text('Mapa GPS de Flota en Vivo'), findsOneWidget);

      // Regresa al LandingScreen.
      await tester.tap(find.byTooltip('Volver al Inicio'));
      await tester.pumpAndSettle();
      expect(find.byType(LandingScreen), findsOneWidget);

      // Navega hacia DriverShellScreen al pulsar la tarjeta de Chofer.
      await tester.tap(find.text('App Chofer en Terreno'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverShellScreen), findsOneWidget);
      expect(
        find.text('Estado GPS: Transmisión Activa (12–15 s)'),
        findsOneWidget,
      );

      // Regresa al LandingScreen.
      await tester.tap(find.byTooltip('Volver al Inicio'));
      await tester.pumpAndSettle();
      expect(find.byType(LandingScreen), findsOneWidget);
    },
  );

  testWidgets(
    'LandingScreen se adapta al diseño móvil (< 850px) y permite navegar',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const ProviderScope(child: EcoRutaApp()));
      await tester.pumpAndSettle();

      expect(find.text('EcoRuta Temuco'), findsOneWidget);
      expect(find.text('Portal Administrador'), findsOneWidget);
      expect(find.text('App Chofer en Terreno'), findsOneWidget);

      await tester.ensureVisible(find.text('App Chofer en Terreno'));
      await tester.tap(find.text('App Chofer en Terreno'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverShellScreen), findsOneWidget);
    },
  );
}
