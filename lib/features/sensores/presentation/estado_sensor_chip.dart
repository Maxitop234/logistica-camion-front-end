import 'package:flutter/material.dart';

import '../../../core/theme/eco_colors.dart';
import '../domain/dispositivo.dart';

/// Píldora con el estado de conexión de un sensor (ícono y texto, no solo color).
class EstadoSensorChip extends StatelessWidget {
  const EstadoSensorChip({super.key, required this.estado});

  final EstadoConexion estado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (Color fondo, Color texto, IconData icono) = switch (estado) {
      EstadoConexion.enLinea => (
        eco.exitoContenedor,
        eco.onExitoContenedor,
        Icons.sensors_rounded,
      ),
      EstadoConexion.sinReportar => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.sensors_off_rounded,
      ),
      EstadoConexion.esperandoLectura => (
        eco.infoContenedor,
        eco.onInfoContenedor,
        Icons.hourglass_top_rounded,
      ),
      EstadoConexion.bateriaBaja => (
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.battery_alert_rounded,
      ),
      EstadoConexion.pendiente => (
        eco.infoContenedor,
        eco.onInfoContenedor,
        Icons.hourglass_top_rounded,
      ),
      EstadoConexion.desactivado => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.block_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 16, color: texto),
          const SizedBox(width: 6),
          Text(
            estado.etiqueta,
            style: TextStyle(
              color: texto,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
