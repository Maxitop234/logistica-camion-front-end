import 'package:flutter/material.dart';

/// Colores propios de EcoRuta que no existen en [ColorScheme]: degradados de
/// fondo, banners, sombras, estados de las paradas y colores del logo.
///
/// Es una [ThemeExtension]: cada tema (claro u oscuro) lleva su propia
/// instancia y las pantallas la leen con `context.eco`. Así ninguna pantalla
/// necesita colores fijos.
@immutable
class EcoColors extends ThemeExtension<EcoColors> {
  const EcoColors({
    required this.fondoSuperior,
    required this.fondoInferior,
    required this.heroInicio,
    required this.heroFin,
    required this.onHero,
    required this.onHeroSuave,
    required this.sombra,
    required this.exito,
    required this.exitoContenedor,
    required this.onExitoContenedor,
    required this.pendiente,
    required this.pendienteContenedor,
    required this.onPendienteContenedor,
    required this.logoA,
    required this.logoB,
    required this.logoC,
  });

  /// Degradado de fondo de toda la app (de arriba hacia abajo).
  final Color fondoSuperior;
  final Color fondoInferior;

  /// Degradado de los banners de cabecera y color de su texto.
  final Color heroInicio;
  final Color heroFin;
  final Color onHero;
  final Color onHeroSuave;

  /// Color base de las sombras suaves de las tarjetas.
  final Color sombra;

  /// Estado "recolectado / correcto" (color de ícono y par contenedor/texto).
  final Color exito;
  final Color exitoContenedor;
  final Color onExitoContenedor;

  /// Estado "pendiente" (color de ícono y par contenedor/texto).
  final Color pendiente;
  final Color pendienteContenedor;
  final Color onPendienteContenedor;

  /// Los tres verdes de las flechas del símbolo de reciclaje.
  final Color logoA;
  final Color logoB;
  final Color logoC;

  /// Paleta del modo claro: degradado verde muy suave (nunca blanco puro).
  static const EcoColors claro = EcoColors(
    fondoSuperior: Color(0xFFEDF8EF),
    fondoInferior: Color(0xFFD4EBD9),
    heroInicio: Color(0xFFBFE6CB),
    heroFin: Color(0xFFD9F0D0),
    onHero: Color(0xFF12331F),
    onHeroSuave: Color(0xFF2E4B39),
    sombra: Color(0xFF1F4D33),
    exito: Color(0xFF266B45),
    exitoContenedor: Color(0xFFC9EBD4),
    onExitoContenedor: Color(0xFF11351F),
    pendiente: Color(0xFF8A5A00),
    pendienteContenedor: Color(0xFFFBEBC2),
    onPendienteContenedor: Color(0xFF4A3500),
    logoA: Color(0xFF2A7F52),
    logoB: Color(0xFF3F9E68),
    logoC: Color(0xFF5DB47F),
  );

  /// Paleta del modo oscuro: verdes profundos con acentos pastel.
  static const EcoColors oscuro = EcoColors(
    fondoSuperior: Color(0xFF12281D),
    fondoInferior: Color(0xFF0A1711),
    heroInicio: Color(0xFF2A6445),
    heroFin: Color(0xFF235439),
    onHero: Color(0xFFEAF7EE),
    onHeroSuave: Color(0xFFD4EADB),
    sombra: Color(0xFF000000),
    exito: Color(0xFF8FD3A8),
    exitoContenedor: Color(0xFF245C3E),
    onExitoContenedor: Color(0xFFD2F1DC),
    pendiente: Color(0xFFF0D27A),
    pendienteContenedor: Color(0xFF5A4412),
    onPendienteContenedor: Color(0xFFFBEBC2),
    logoA: Color(0xFF6FCF97),
    logoB: Color(0xFF8FDDAE),
    logoC: Color(0xFFB2EAC6),
  );

  @override
  EcoColors copyWith({
    Color? fondoSuperior,
    Color? fondoInferior,
    Color? heroInicio,
    Color? heroFin,
    Color? onHero,
    Color? onHeroSuave,
    Color? sombra,
    Color? exito,
    Color? exitoContenedor,
    Color? onExitoContenedor,
    Color? pendiente,
    Color? pendienteContenedor,
    Color? onPendienteContenedor,
    Color? logoA,
    Color? logoB,
    Color? logoC,
  }) {
    return EcoColors(
      fondoSuperior: fondoSuperior ?? this.fondoSuperior,
      fondoInferior: fondoInferior ?? this.fondoInferior,
      heroInicio: heroInicio ?? this.heroInicio,
      heroFin: heroFin ?? this.heroFin,
      onHero: onHero ?? this.onHero,
      onHeroSuave: onHeroSuave ?? this.onHeroSuave,
      sombra: sombra ?? this.sombra,
      exito: exito ?? this.exito,
      exitoContenedor: exitoContenedor ?? this.exitoContenedor,
      onExitoContenedor: onExitoContenedor ?? this.onExitoContenedor,
      pendiente: pendiente ?? this.pendiente,
      pendienteContenedor: pendienteContenedor ?? this.pendienteContenedor,
      onPendienteContenedor:
          onPendienteContenedor ?? this.onPendienteContenedor,
      logoA: logoA ?? this.logoA,
      logoB: logoB ?? this.logoB,
      logoC: logoC ?? this.logoC,
    );
  }

  /// Interpola color a color (se usa si el tema se anima al cambiar).
  @override
  EcoColors lerp(ThemeExtension<EcoColors>? other, double t) {
    if (other is! EcoColors) {
      return this;
    }
    Color mezcla(Color a, Color b) => Color.lerp(a, b, t)!;
    return EcoColors(
      fondoSuperior: mezcla(fondoSuperior, other.fondoSuperior),
      fondoInferior: mezcla(fondoInferior, other.fondoInferior),
      heroInicio: mezcla(heroInicio, other.heroInicio),
      heroFin: mezcla(heroFin, other.heroFin),
      onHero: mezcla(onHero, other.onHero),
      onHeroSuave: mezcla(onHeroSuave, other.onHeroSuave),
      sombra: mezcla(sombra, other.sombra),
      exito: mezcla(exito, other.exito),
      exitoContenedor: mezcla(exitoContenedor, other.exitoContenedor),
      onExitoContenedor: mezcla(onExitoContenedor, other.onExitoContenedor),
      pendiente: mezcla(pendiente, other.pendiente),
      pendienteContenedor: mezcla(
        pendienteContenedor,
        other.pendienteContenedor,
      ),
      onPendienteContenedor: mezcla(
        onPendienteContenedor,
        other.onPendienteContenedor,
      ),
      logoA: mezcla(logoA, other.logoA),
      logoB: mezcla(logoB, other.logoB),
      logoC: mezcla(logoC, other.logoC),
    );
  }
}

/// Acceso corto a los colores propios: `context.eco.exito`.
extension EcoColorsContext on BuildContext {
  EcoColors get eco => Theme.of(this).extension<EcoColors>()!;
}
