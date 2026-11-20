import 'package:flutter/material.dart';

import '../../../core/theme/eco_colors.dart';
import '../domain/licencia_chofer.dart';

/// Insignia visual con color e ícono diferenciados para los 3 estados de
/// verificación de licencia:
/// - Sin PDF: naranjo + documento faltante.
/// - PDF subido (por revisar): azul/celeste + ícono de revisión.
/// - Verificada: verde + escudo de verificación.
class LicenciaEstadoBadge extends StatelessWidget {
  const LicenciaEstadoBadge({super.key, required this.licencia});

  final LicenciaChofer licencia;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final (Color fondo, Color fg, IconData icono, String etiqueta) =
        licencia.esVerificada
        ? (
            eco.exitoContenedor,
            eco.onExitoContenedor,
            Icons.verified_user_rounded,
            licencia.etiquetaCorta,
          )
        : licencia.tieneArchivo
        ? (
            eco.infoContenedor,
            eco.onInfoContenedor,
            Icons.find_in_page_outlined,
            licencia.etiquetaCorta,
          )
        : (
            eco.pendienteContenedor,
            eco.onPendienteContenedor,
            Icons.upload_file_outlined,
            licencia.etiquetaCorta,
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 16, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              etiqueta,
              style: TextStyle(
                color: fg,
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
