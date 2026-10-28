import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/landing/presentation/landing_screen.dart';

void main() {
  runApp(const ProviderScope(child: EcoRutaApp()));
}

/// Aplicación principal de EcoRuta Temuco (Somos Terranova).
class EcoRutaApp extends StatelessWidget {
  const EcoRutaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoRuta Temuco · Somos Terranova',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: const LandingScreen(),
    );
  }
}
