import 'package:flutter/material.dart';

import '../../../core/theme/eco_colors.dart';
import '../domain/licencia_chofer.dart';

/// Especificación visual unificada (etiqueta, ícono y colores del tema) para
/// los 4 estados posibles de la licencia de conducir, compartida entre la vista
/// del administrador y la del chofer.
@immutable
class LicenciaEstadoVisual {
  const LicenciaEstadoVisual({
    required this.etiqueta,
    required this.icono,
    required this.fondo,
    required this.primerPlano,
  });

  /// Resuelve etiqueta, ícono y colores desde [EcoColors] y [ColorScheme]:
  /// - Sin PDF: gris (`neutroContenedor`) + `Icons.upload_file`
  /// - En revisión: ámbar/naranjo (`pendienteContenedor`) + `Icons.hourglass_top`
  /// - Verificada: verde (`exitoContenedor`) + `Icons.verified`
  /// - Rechazada: rojo (`errorContainer`) + `Icons.gpp_bad`
  factory LicenciaEstadoVisual.desde(
    BuildContext context,
    LicenciaChofer licencia,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    if (licencia.esVerificada) {
      return LicenciaEstadoVisual(
        etiqueta: 'Verificada',
        icono: Icons.verified,
        fondo: eco.exitoContenedor,
        primerPlano: eco.onExitoContenedor,
      );
    }
    if (licencia.esRechazada) {
      return LicenciaEstadoVisual(
        etiqueta: 'Rechazada',
        icono: Icons.gpp_bad,
        fondo: scheme.errorContainer,
        primerPlano: scheme.onErrorContainer,
      );
    }
    if (licencia.tieneArchivo) {
      return LicenciaEstadoVisual(
        etiqueta: 'En revisión',
        icono: Icons.hourglass_top,
        fondo: eco.pendienteContenedor,
        primerPlano: eco.onPendienteContenedor,
      );
    }
    return LicenciaEstadoVisual(
      etiqueta: 'Sin PDF',
      icono: Icons.upload_file,
      fondo: eco.neutroContenedor,
      primerPlano: eco.onNeutroContenedor,
    );
  }

  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color primerPlano;
}

/// Chip de estado de licencia que reutiliza [LicenciaEstadoVisual].
class LicenciaEstadoBadge extends StatelessWidget {
  const LicenciaEstadoBadge({super.key, required this.licencia});

  final LicenciaChofer licencia;

  @override
  Widget build(BuildContext context) {
    final visual = LicenciaEstadoVisual.desde(context, licencia);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: visual.fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(visual.icono, size: 16, color: visual.primerPlano),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              visual.etiqueta,
              style: TextStyle(
                color: visual.primerPlano,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón «Licencia» con texto fijo y el mismo color e ícono del tema que
/// [LicenciaEstadoBadge] para cada estado (≥ 48×48 px).
class LicenciaEstadoButton extends StatelessWidget {
  const LicenciaEstadoButton({
    super.key,
    required this.licencia,
    required this.onPressed,
  });

  final LicenciaChofer licencia;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final visual = LicenciaEstadoVisual.desde(context, licencia);

    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: visual.fondo,
        foregroundColor: visual.primerPlano,
      ),
      onPressed: onPressed,
      icon: Icon(visual.icono),
      label: const Text('Licencia'),
    );
  }
}
