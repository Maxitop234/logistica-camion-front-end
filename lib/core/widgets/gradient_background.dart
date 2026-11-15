import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';

/// Fondo de toda la app: degradado verde suave del tema (claro u oscuro).
///
/// Se coloca una sola vez en `MaterialApp.builder`, detrás de todas las
/// pantallas, que usan Scaffold transparente. Usa [LinearGradient] (barato);
/// no hay desenfoques ni filtros.
class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[eco.fondoSuperior, eco.fondoInferior],
        ),
      ),
      child: child,
    );
  }
}
