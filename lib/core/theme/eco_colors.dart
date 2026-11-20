import 'package:flutter/material.dart';

/// Colores propios de EcoRuta que no existen en [ColorScheme]: degradado y
/// paisaje del fondo, banners, sombras, estados de las paradas y colores del
/// logo.
///
/// Es una [ThemeExtension]: cada tema (claro u oscuro) lleva su propia
/// instancia y las pantallas la leen con `context.eco`. Así ninguna pantalla
/// necesita colores fijos.
@immutable
class EcoColors extends ThemeExtension<EcoColors> {
  const EcoColors({
    required this.fondoSuperior,
    required this.fondoInferior,
    required this.paisajeLejano,
    required this.paisajeMedio,
    required this.paisajeCercano,
    required this.paisajeCamino,
    required this.hero,
    required this.onHero,
    required this.onHeroSuave,
    required this.sombra,
    required this.exito,
    required this.exitoContenedor,
    required this.onExitoContenedor,
    required this.pendiente,
    required this.pendienteContenedor,
    required this.onPendienteContenedor,
    required this.info,
    required this.infoContenedor,
    required this.onInfoContenedor,
    required this.neutroContenedor,
    required this.onNeutroContenedor,
    required this.logoClaro,
    required this.logoOscuro,
  });

  /// Degradado de fondo de toda la app (de arriba hacia abajo).
  final Color fondoSuperior;
  final Color fondoInferior;

  /// Capas de la ilustración de fondo (Araucanía): volcán y cerros lejanos.
  final Color paisajeLejano;

  /// Cerros intermedios.
  final Color paisajeMedio;

  /// Cerros cercanos y araucarias.
  final Color paisajeCercano;

  /// Camino curvo que representa las rutas.
  final Color paisajeCamino;

  /// Color sólido de los banners de cabecera y de su texto.
  final Color hero;
  final Color onHero;
  final Color onHeroSuave;

  /// Color base de las sombras suaves de las tarjetas.
  final Color sombra;

  /// Estado "recolectado / correcto" (ícono y par contenedor/texto).
  final Color exito;
  final Color exitoContenedor;
  final Color onExitoContenedor;

  /// Estado "pendiente" (ícono y par contenedor/texto).
  final Color pendiente;
  final Color pendienteContenedor;
  final Color onPendienteContenedor;

  /// Estado "en revisión / informativo" (azul/celeste con contraste >= 4.5:1).
  final Color info;
  final Color infoContenedor;
  final Color onInfoContenedor;

  /// Estado neutro / sin archivo (gris con contraste >= 4.5:1).
  final Color neutroContenedor;
  final Color onNeutroContenedor;

  /// Verde claro del símbolo de reciclaje (cuerpo y punta).
  final Color logoClaro;

  /// Verde oscuro del símbolo (cola de cada flecha).
  final Color logoOscuro;

  /// Paleta del modo claro: verde muy suave que pasa a verde pastel hacia abajo.
  static const EcoColors claro = EcoColors(
    fondoSuperior: Color(0xFFEDF8EF),
    fondoInferior: Color(0xFFD4EBD9),
    paisajeLejano: Color(0xFFE3F2E8),
    paisajeMedio: Color(0xFFDAEDE0),
    paisajeCercano: Color(0xFFCFE8D6),
    paisajeCamino: Color(0xFFE6F4EA),
    hero: Color(0xFFC9E8D2),
    onHero: Color(0xFF12331F),
    onHeroSuave: Color(0xFF2E4B39),
    sombra: Color(0xFF1F4D33),
    exito: Color(0xFF266B45),
    exitoContenedor: Color(0xFFC9EBD4),
    onExitoContenedor: Color(0xFF11351F),
    pendiente: Color(0xFF8A5A00),
    pendienteContenedor: Color(0xFFFBEBC2),
    onPendienteContenedor: Color(0xFF4A3500),
    info: Color(0xFF0E5A8A),
    infoContenedor: Color(0xFFD6ECFA),
    onInfoContenedor: Color(0xFF0B3D5E),
    neutroContenedor: Color(0xFFE5E9E6),
    onNeutroContenedor: Color(0xFF333B36),
    logoClaro: Color(0xFF96C232),
    logoOscuro: Color(0xFF7FAC30),
  );

  /// Paleta del modo oscuro: de verde muy oscuro a verde oscuro, sin brillos.
  static const EcoColors oscuro = EcoColors(
    fondoSuperior: Color(0xFF081510),
    fondoInferior: Color(0xFF1F4A34),
    paisajeLejano: Color(0xFF1B3F2D),
    paisajeMedio: Color(0xFF21503A),
    paisajeCercano: Color(0xFF285C43),
    paisajeCamino: Color(0xFF336B50),
    hero: Color(0xFF265B40),
    onHero: Color(0xFFEAF7EE),
    onHeroSuave: Color(0xFFD4EADB),
    sombra: Color(0xFF000000),
    exito: Color(0xFF8FD3A8),
    exitoContenedor: Color(0xFF245C3E),
    onExitoContenedor: Color(0xFFD2F1DC),
    pendiente: Color(0xFFF0D27A),
    pendienteContenedor: Color(0xFF5A4412),
    onPendienteContenedor: Color(0xFFFBEBC2),
    info: Color(0xFF8CCCF7),
    infoContenedor: Color(0xFF123F5C),
    onInfoContenedor: Color(0xFFD8F0FF),
    neutroContenedor: Color(0xFF2D3531),
    onNeutroContenedor: Color(0xFFE0E5E2),
    logoClaro: Color(0xFF96C232),
    logoOscuro: Color(0xFF7FAC30),
  );

  @override
  EcoColors copyWith({
    Color? fondoSuperior,
    Color? fondoInferior,
    Color? paisajeLejano,
    Color? paisajeMedio,
    Color? paisajeCercano,
    Color? paisajeCamino,
    Color? hero,
    Color? onHero,
    Color? onHeroSuave,
    Color? sombra,
    Color? exito,
    Color? exitoContenedor,
    Color? onExitoContenedor,
    Color? pendiente,
    Color? pendienteContenedor,
    Color? onPendienteContenedor,
    Color? info,
    Color? infoContenedor,
    Color? onInfoContenedor,
    Color? neutroContenedor,
    Color? onNeutroContenedor,
    Color? logoClaro,
    Color? logoOscuro,
  }) {
    return EcoColors(
      fondoSuperior: fondoSuperior ?? this.fondoSuperior,
      fondoInferior: fondoInferior ?? this.fondoInferior,
      paisajeLejano: paisajeLejano ?? this.paisajeLejano,
      paisajeMedio: paisajeMedio ?? this.paisajeMedio,
      paisajeCercano: paisajeCercano ?? this.paisajeCercano,
      paisajeCamino: paisajeCamino ?? this.paisajeCamino,
      hero: hero ?? this.hero,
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
      info: info ?? this.info,
      infoContenedor: infoContenedor ?? this.infoContenedor,
      onInfoContenedor: onInfoContenedor ?? this.onInfoContenedor,
      neutroContenedor: neutroContenedor ?? this.neutroContenedor,
      onNeutroContenedor: onNeutroContenedor ?? this.onNeutroContenedor,
      logoClaro: logoClaro ?? this.logoClaro,
      logoOscuro: logoOscuro ?? this.logoOscuro,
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
      paisajeLejano: mezcla(paisajeLejano, other.paisajeLejano),
      paisajeMedio: mezcla(paisajeMedio, other.paisajeMedio),
      paisajeCercano: mezcla(paisajeCercano, other.paisajeCercano),
      paisajeCamino: mezcla(paisajeCamino, other.paisajeCamino),
      hero: mezcla(hero, other.hero),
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
      info: mezcla(info, other.info),
      infoContenedor: mezcla(infoContenedor, other.infoContenedor),
      onInfoContenedor: mezcla(onInfoContenedor, other.onInfoContenedor),
      neutroContenedor: mezcla(neutroContenedor, other.neutroContenedor),
      onNeutroContenedor: mezcla(onNeutroContenedor, other.onNeutroContenedor),
      logoClaro: mezcla(logoClaro, other.logoClaro),
      logoOscuro: mezcla(logoOscuro, other.logoOscuro),
    );
  }
}

/// Acceso corto a los colores propios: `context.eco.exito`.
extension EcoColorsContext on BuildContext {
  EcoColors get eco => Theme.of(this).extension<EcoColors>()!;
}
