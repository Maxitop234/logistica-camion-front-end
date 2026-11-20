import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';
import 'chofer_form_dialog.dart';
import 'chofer_licencia_dialog.dart';
import 'desactivar_chofer_dialog.dart';

/// Mantenedor de choferes en grilla responsiva: listar, crear, editar, revisar
/// licencia, desactivar con motivos predeterminados y reactivar manualmente
/// mediante interruptor tipo píldora.
class ChoferesScreen extends ConsumerWidget {
  const ChoferesScreen({super.key});

  Future<void> _desactivar(
    BuildContext context,
    WidgetRef ref,
    Chofer chofer,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirMotivoDesactivacionChofer(
      context,
      nombreChofer: chofer.nombre,
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref
          .read(choferesProvider.notifier)
          .desactivar(chofer.id, motivo: motivo);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  Future<void> _reactivar(
    BuildContext context,
    WidgetRef ref,
    Chofer chofer,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Reactivar chofer'),
        content: Text(
          '¿Reactivar la cuenta de ${chofer.nombre}? '
          'Podrá volver a operar en la app de inmediato y se limpiará el '
          'estado de desactivación actual.',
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
      await ref.read(choferesProvider.notifier).reactivar(chofer.id);
      showEcoSnackBar(
        messenger,
        'Cuenta de ${chofer.nombre} reactivada.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choferes = ref.watch(choferesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'Choferes',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: () => showChoferFormDialog(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Nuevo chofer'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: choferes.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException ? e.message : 'No se pudo cargar.',
              onRetry: () => ref.invalidate(choferesProvider),
            ),
            data: (List<Chofer> lista) => lista.isEmpty
                ? const Center(child: Text('No hay choferes registrados.'))
                : EcoCardGrid<Chofer>(
                    items: lista,
                    itemBuilder: (BuildContext context, Chofer chofer) =>
                        _ChoferCard(
                          chofer: chofer,
                          onToggleActivo: (bool activar) => activar
                              ? _reactivar(context, ref, chofer)
                              : _desactivar(context, ref, chofer),
                          onRevisarLicencia: () =>
                              showChoferLicenciaDialog(context, chofer),
                          onEdit: () =>
                              showChoferFormDialog(context, chofer: chofer),
                        ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ChoferCard extends StatelessWidget {
  const _ChoferCard({
    required this.chofer,
    required this.onToggleActivo,
    required this.onRevisarLicencia,
    required this.onEdit,
  });

  final Chofer chofer;
  final ValueChanged<bool> onToggleActivo;
  final VoidCallback onRevisarLicencia;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final lic = chofer.licencia;

    final (String estadoTexto, Color bgEstado, Color fgEstado) =
        !chofer.isActive
        ? ('Cuenta inactiva', scheme.errorContainer, scheme.onErrorContainer)
        : chofer.disponible
        ? ('Disponible', eco.exitoContenedor, eco.onExitoContenedor)
        : (
            'No disponible',
            eco.pendienteContenedor,
            eco.onPendienteContenedor,
          );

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
                // 1. Cabecera: EcoChoferAvatar + nombre/correo + Switch.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    EcoChoferAvatar(
                      config: chofer.avatar,
                      size: 52,
                      semanticLabel: 'Avatar de ${chofer.nombre}',
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            chofer.nombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            chofer.email,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    EcoEstadoSwitch(
                      value: chofer.isActive,
                      tooltip: chofer.isActive
                          ? 'Desactivar ${chofer.nombre}'
                          : 'Reactivar ${chofer.nombre}',
                      onChanged: onToggleActivo,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // 2. Cuerpo estructurado: chips de estado, licencia y PDF.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _ChipEtiqueta(
                      texto: estadoTexto,
                      fondo: bgEstado,
                      colorTexto: fgEstado,
                    ),
                    _ChipEtiqueta(
                      texto: 'Licencia ${chofer.licenciaClase}',
                      fondo: scheme.secondaryContainer,
                      colorTexto: scheme.onSecondaryContainer,
                    ),
                    EcoStatusBadge(
                      label: lic.etiquetaCorta,
                      ok: lic.esVerificada,
                    ),
                    if (lic.borradoHabilitado)
                      _ChipEtiqueta(
                        texto: 'Borrado habilitado',
                        fondo: eco.pendienteContenedor,
                        colorTexto: eco.onPendienteContenedor,
                      ),
                  ],
                ),
                Divider(height: 22, color: scheme.outlineVariant),
                EcoDatoFila(
                  icon: Icons.local_shipping_outlined,
                  etiqueta: 'Camión',
                  valor: chofer.camionPatente ?? 'Sin asignar',
                ),
                if (!chofer.isActive &&
                    chofer.motivoDesactivacion != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: scheme.onErrorContainer,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Motivo desactivación: ${chofer.motivoDesactivacion}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            // 3. Pie: botones Licencia / Revisar PDF y Editar (ambos ≥ 48×48).
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: onRevisarLicencia,
                    icon: Icon(
                      lic.esVerificada
                          ? Icons.verified_user_rounded
                          : Icons.picture_as_pdf_outlined,
                    ),
                    label: Text(lic.tieneArchivo ? 'Revisar PDF' : 'Licencia'),
                  ),
                  Tooltip(
                    message: 'Editar ${chofer.nombre}',
                    child: FilledButton.tonalIcon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Editar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipEtiqueta extends StatelessWidget {
  const _ChipEtiqueta({
    required this.texto,
    required this.fondo,
    required this.colorTexto,
  });

  final String texto;
  final Color fondo;
  final Color colorTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: colorTexto,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
