import 'package:flutter/material.dart';

/// Duración estándar de las transiciones: cortas para gama baja.
const Duration ecoTransitionDuration = Duration(milliseconds: 220);

/// Cambia entre pantallas con un fundido corto. Si el sistema pide "reducir
/// movimiento" (`disableAnimations`), el cambio es inmediato.
class EcoFadeSwitcher extends StatelessWidget {
  const EcoFadeSwitcher({super.key, required this.child});

  /// Contenido actual; cámbiale la `key` para disparar la transición.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reducir = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reducir ? Duration.zero : ecoTransitionDuration,
      transitionBuilder: (Widget hijo, Animation<double> animacion) =>
          FadeTransition(opacity: animacion, child: hijo),
      child: child,
    );
  }
}
