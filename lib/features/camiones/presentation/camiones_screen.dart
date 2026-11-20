import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_camion_icon.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/motivo_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/camiones_notifier.dart';
import '../domain/camion.dart';
import 'camion_form_dialog.dart';

/// Mantenedor de camiones en grilla responsiva: listar, crear, editar,
/// desactivar y reactivar mediante interruptor tipo píldora.
class CamionesScreen extends ConsumerWidget {
  const CamionesScreen({super.key});

  Future<void> _desactivar(
    BuildContext context,
    WidgetRef ref,
    Camion camion,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirMotivoDesactivacion(
      context,
      titulo: 'Desactivar camión',
      mensaje: '¿Desactivar el camión ${camion.patente}?',
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref
          .read(camionesProvider.notifier)
          .desactivar(camion.id, motivo: motivo);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  Future<void> _reactivar(
    BuildContext context,
    WidgetRef ref,
    Camion camion,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Reactivar camión'),
        content: Text(
          '¿Reactivar el camión ${camion.patente} y dejarlo en estado '
          'disponible?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reactivar'),
          ),
        ],
      ),
    );
    if (confirmado != true) {
      return;
    }
    try {
      await ref.read(camionesProvider.notifier).reactivar(camion.id);
      showEcoSnackBar(
        messenger,
        'Camión ${camion.patente} reactivado como disponible.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final camiones = ref.watch(camionesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Camiones',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => showCamionFormDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Nuevo camión'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: camiones.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException ? e.message : 'No se pudo cargar.',
              onRetry: () => ref.invalidate(camionesProvider),
            ),
            data: (List<Camion> lista) => lista.isEmpty
                ? const Center(child: Text('No hay camiones registrados.'))
                : EcoCardGrid<Camion>(
                    items: lista,
                    itemBuilder: (BuildContext context, Camion camion) =>
                        _CamionCard(
                          camion: camion,
                          onToggleEstado: (bool activar) => activar
                              ? _reactivar(context, ref, camion)
                              : _desactivar(context, ref, camion),
                          onEdit: () =>
                              showCamionFormDialog(context, camion: camion),
                        ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _CamionCard extends StatelessWidget {
  const _CamionCard({
    required this.camion,
    required this.onToggleEstado,
    required this.onEdit,
  });

  final Camion camion;
  final ValueChanged<bool> onToggleEstado;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final estaActivo = camion.estadoOperativo != 'inactivo';
    final (Color bgEstado, Color fgEstado, IconData iconoEstado) =
        switch (camion.estadoOperativo) {
          'disponible' => (
            eco.exitoContenedor,
            eco.onExitoContenedor,
            Icons.check_circle_outline_rounded,
          ),
          'en_ruta' => (
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
            Icons.alt_route_rounded,
          ),
          'mantenimiento' => (
            eco.pendienteContenedor,
            eco.onPendienteContenedor,
            Icons.build_outlined,
          ),
          _ => (
            scheme.errorContainer,
            scheme.onErrorContainer,
            Icons.pause_circle_outline_rounded,
          ),
        };

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 1. Cabecera: ilustración fija + patente destacada + Switch.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const EcoCamionIcon(size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: scheme.outlineVariant,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            camion.patente,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              letterSpacing: 0.8,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    EcoEstadoSwitch(
                      value: estaActivo,
                      tooltip: estaActivo
                          ? 'Desactivar ${camion.patente}'
                          : 'Reactivar ${camion.patente}',
                      onChanged: onToggleEstado,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // 2. Cuerpo estructurado: marca/modelo/año, estado y detalles.
                Text(
                  '${camion.marca} ${camion.modelo}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Año ${camion.anio}',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bgEstado,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(iconoEstado, size: 16, color: fgEstado),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          estadosOperativos[camion.estadoOperativo] ??
                              camion.estadoOperativo,
                          style: TextStyle(
                            color: fgEstado,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 22, color: scheme.outlineVariant),
                EcoDatoFila(
                  icon: Icons.scale_outlined,
                  etiqueta: 'Capacidad',
                  valor: '${camion.capacidadKg.toStringAsFixed(0)} kg',
                ),
                const SizedBox(height: 8),
                EcoDatoFila(
                  icon: Icons.person_outline_rounded,
                  etiqueta: 'Chofer',
                  valor: camion.choferNombre ?? 'Sin asignar',
                ),
              ],
            ),
            // 3. Pie: botón Editar (≥ 48×48 px).
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                width: double.infinity,
                child: Tooltip(
                  message: 'Editar ${camion.patente}',
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
