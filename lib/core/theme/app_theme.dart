import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'eco_colors.dart';

/// Temas claro y oscuro de EcoRuta Temuco (Terranova Trunkay).
///
/// Aquí vive TODA la paleta: los [ColorScheme] de abajo y la extensión
/// [EcoColors]. Las pantallas solo leen colores desde `Theme.of(context)`
/// (`colorScheme`) o `context.eco`; no definen colores propios.
class AppTheme {
  const AppTheme._();

  /// Tema claro: verdes pastel sobre un degradado verde muy suave.
  static final ThemeData lightTheme = _construir(
    const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF266B45),
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFFC9EBD4),
      onPrimaryContainer: Color(0xFF11351F),
      secondary: Color(0xFF3B7A5E),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFD6EEDD),
      onSecondaryContainer: Color(0xFF143A27),
      tertiary: Color(0xFF55781F),
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Color(0xFFE3F1C6),
      onTertiaryContainer: Color(0xFF2B3D0B),
      error: Color(0xFFB3261E),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFF9DEDC),
      onErrorContainer: Color(0xFF410E0B),
      surface: Color(0xFFF1F8F2),
      onSurface: Color(0xFF15301F),
      onSurfaceVariant: Color(0xFF40584A),
      surfaceContainerLowest: Color(0xFFFBFEFB),
      surfaceContainerLow: Color(0xFFF6FBF6),
      surfaceContainer: Color(0xFFEAF4EC),
      surfaceContainerHigh: Color(0xFFE2EFE5),
      surfaceContainerHighest: Color(0xFFD9E9DD),
      outline: Color(0xFF6B8574),
      outlineVariant: Color(0xFFC2D8C8),
      shadow: Color(0xFF1F4D33),
      inverseSurface: Color(0xFF254033),
      onInverseSurface: Color(0xFFE8F5EB),
      inversePrimary: Color(0xFF8FD3A8),
    ),
    EcoColors.claro,
  );

  /// Tema oscuro: verdes profundos con acentos pastel.
  static final ThemeData darkTheme = _construir(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF8FD3A8),
      onPrimary: Color(0xFF0B2A19),
      primaryContainer: Color(0xFF245C3E),
      onPrimaryContainer: Color(0xFFD2F1DC),
      secondary: Color(0xFFA3D4B6),
      onSecondary: Color(0xFF0F2E1D),
      secondaryContainer: Color(0xFF2D5A43),
      onSecondaryContainer: Color(0xFFD3EEDD),
      tertiary: Color(0xFFC5DE8C),
      onTertiary: Color(0xFF24340A),
      tertiaryContainer: Color(0xFF475F1E),
      onTertiaryContainer: Color(0xFFE3F1C6),
      error: Color(0xFFF2B8B5),
      onError: Color(0xFF601410),
      errorContainer: Color(0xFF8C1D18),
      onErrorContainer: Color(0xFFF9DEDC),
      surface: Color(0xFF0F2218),
      onSurface: Color(0xFFE3F2E7),
      onSurfaceVariant: Color(0xFFB4CBBB),
      surfaceContainerLowest: Color(0xFF0A1A12),
      surfaceContainerLow: Color(0xFF142B20),
      surfaceContainer: Color(0xFF183326),
      surfaceContainerHigh: Color(0xFF214035),
      surfaceContainerHighest: Color(0xFF29493D),
      outline: Color(0xFF7F9C89),
      outlineVariant: Color(0xFF35503F),
      shadow: Color(0xFF000000),
      inverseSurface: Color(0xFFE3F2E7),
      onInverseSurface: Color(0xFF1B372B),
      inversePrimary: Color(0xFF266B45),
    ),
    EcoColors.oscuro,
  );

  /// Espaciado base (escala de 4 px) para separar bloques y controles.
  static const double espacioXs = 4;
  static const double espacioS = 8;
  static const double espacioM = 16;
  static const double espacioL = 24;

  /// Ancho máximo de la columna de contenido: celular/tablet del chofer,
  /// secciones del administrador y mantenedores con tarjetas en cuadrícula.
  static const double anchoContenidoChofer = 900;
  static const double anchoContenidoAdmin = 1000;
  static const double anchoContenidoGestion = 1440;

  /// Ancho máximo de un bloque de texto o de una columna de botones, para que
  /// los párrafos largos sigan siendo legibles.
  static const double anchoTexto = 640;

  /// Opacidad de las tarjetas (0.9): se ve levemente el fondo detrás.
  static const double opacidadTarjeta = 0.9;

  /// Radio de las tarjetas y paneles grandes.
  static const double radioTarjeta = 24;

  /// Radio de campos, botones y chips.
  static const double radioControl = 16;

  /// Arma un [ThemeData] Material 3 a partir de la paleta recibida.
  static ThemeData _construir(ColorScheme scheme, EcoColors eco) {
    final esClaro = scheme.brightness == Brightness.light;
    final controlRedondeado = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radioControl),
    );
    OutlineInputBorder borde(Color color, [double ancho = 0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioControl),
          borderSide: ancho == 0
              ? BorderSide.none
              : BorderSide(color: color, width: ancho),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Ningún texto por debajo de 14 px (los estilos pequeños de Material
      // miden 11-12).
      textTheme: const TextTheme(
        bodySmall: TextStyle(fontSize: 14),
        labelSmall: TextStyle(fontSize: 14),
        labelMedium: TextStyle(fontSize: 14),
      ),
      extensions: <ThemeExtension<dynamic>>[eco],
      // Transparente: el degradado lo pinta GradientBackground una sola vez
      // detrás de todas las pantallas.
      scaffoldBackgroundColor: Colors.transparent,
      // Ripple clásico: el efecto "sparkle" usa shaders y pesa en gama baja.
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: esClaro ? Brightness.dark : Brightness.light,
          statusBarBrightness: esClaro ? Brightness.light : Brightness.dark,
        ),
      ),
      cardTheme: CardThemeData(
        // Sólida (sin degradado) y apenas translúcida: deja ver el fondo.
        color: scheme.surfaceContainerLow.withValues(alpha: opacidadTarjeta),
        surfaceTintColor: Colors.transparent,
        shadowColor: eco.sombra.withValues(alpha: esClaro ? 0.28 : 0.6),
        elevation: 3,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: borde(scheme.outline),
        enabledBorder: borde(scheme.outline),
        focusedBorder: borde(scheme.primary, 2),
        errorBorder: borde(scheme.error, 1.5),
        focusedErrorBorder: borde(scheme.error, 2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlRedondeado,
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlRedondeado,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: controlRedondeado,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shadowColor: eco.sombra,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shadowColor: eco.sombra,
        elevation: 6,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.secondaryContainer,
        labelStyle: TextStyle(
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide.none,
        shape: controlRedondeado,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.primary,
        shape: controlRedondeado,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: controlRedondeado,
      ),
    );
  }
}
