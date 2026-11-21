import 'package:flutter/material.dart';

import '../theme/eco_colors.dart';

/// Franja discreta visible en toda la aplicación únicamente cuando se compila
/// con `--dart-define=APP_DEMO_MODE=true`.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  static const String texto = 'Ambiente de demostración · historial generado';

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    return Material(
      color: eco.pendienteContenedor,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                Icons.science_outlined,
                size: 16,
                color: eco.onPendienteContenedor,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  texto,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: eco.onPendienteContenedor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
