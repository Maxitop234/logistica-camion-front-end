import 'package:flutter/material.dart';

/// Paleta de colores y configuración de tema Material 3 para EcoRuta Temuco
/// (Terranova Trunkay).
class AppTheme {
  const AppTheme._();

  /// Primary Forest Green (#145A32)
  static const Color primaryForestGreen = Color(0xFF145A32);

  /// Secondary Eco Leaf Green (#2E7D32)
  static const Color secondaryEcoLeafGreen = Color(0xFF2E7D32);

  /// Eco Leaf Highlight (#4CAF50)
  static const Color ecoLeafHighlight = Color(0xFF4CAF50);

  /// Operations Slate Blue (#1F4E78)
  static const Color operationsSlateBlue = Color(0xFF1F4E78);

  /// Light Surface / Background (#F5F8F5)
  static const Color lightBackground = Color(0xFFF5F8F5);

  /// Dark Surface Accent (#0F1F17)
  static const Color darkSurfaceAccent = Color(0xFF0F1F17);

  /// Tema claro institucional (Material 3)
  static ThemeData get lightTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primaryForestGreen,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFD4EFDF),
      onPrimaryContainer: darkSurfaceAccent,
      secondary: secondaryEcoLeafGreen,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFC8E6C9),
      onSecondaryContainer: darkSurfaceAccent,
      tertiary: operationsSlateBlue,
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFFD6E4F0),
      onTertiaryContainer: Color(0xFF0D253A),
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: Colors.white,
      onSurface: darkSurfaceAccent,
      surfaceContainerHighest: Color(0xFFE6EFE8),
      outline: Color(0xFFBDC9C0),
      outlineVariant: Color(0xFFDCE5DE),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryForestGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: primaryForestGreen.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFDCE5DE)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFC8E6C9)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: const TextStyle(
          color: darkSurfaceAccent,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
    );
  }

  /// Tema oscuro institucional (Material 3)
  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: ecoLeafHighlight,
      onPrimary: darkSurfaceAccent,
      primaryContainer: primaryForestGreen,
      onPrimaryContainer: Colors.white,
      secondary: secondaryEcoLeafGreen,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFF1E4620),
      onSecondaryContainer: Color(0xFFC8E6C9),
      tertiary: Color(0xFF64B5F6),
      onTertiary: Color(0xFF0D253A),
      tertiaryContainer: operationsSlateBlue,
      onTertiaryContainer: Colors.white,
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      surface: darkSurfaceAccent,
      onSurface: lightBackground,
      surfaceContainerHighest: Color(0xFF193024),
      outline: Color(0xFF3A5243),
      outlineVariant: Color(0xFF253A2D),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkSurfaceAccent,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurfaceAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF162B20),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF253A2D)),
        ),
      ),
    );
  }
}
