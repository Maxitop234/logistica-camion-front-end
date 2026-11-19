import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/motivo_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';
import 'chofer_form_dialog.dart';
import 'chofer_licencia_dialog.dart';

/// Mantenedor de choferes: listar, crear, editar, revisar licencia y desactivar.
class ChoferesScreen extends ConsumerWidget {
  const ChoferesScreen({super.key});

  Future<void> _desactivar(
    BuildContext context,
    WidgetRef ref,
    Chofer chofer,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirMotivoDesactivacion(
      context,
      titulo: 'Desactivar chofer',
      mensaje:
          '¿Desactivar la cuenta de ${chofer.nombre}? No podrá iniciar sesión.',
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choferes = ref.watch(choferesProvider);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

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
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final chofer = lista[i];
                      final lic = chofer.licencia;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Icon(
                                      Icons.badge_outlined,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                          '${chofer.email} · Licencia ${chofer.licenciaClase} · '
                                          '${!chofer.isActive
                                              ? 'Cuenta inactiva'
                                              : chofer.disponible
                                              ? 'Disponible'
                                              : 'No disponible'}'
                                          '${chofer.camionPatente != null ? ' · Camión ${chofer.camionPatente}' : ''}',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  EcoStatusBadge(
                                    label: lic.etiquetaCorta,
                                    ok: lic.esVerificada,
                                  ),
                                  if (lic.borradoHabilitado)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: eco.pendienteContenedor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Borrado habilitado',
                                        style: TextStyle(
                                          color: eco.onPendienteContenedor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: () => showChoferLicenciaDialog(
                                      context,
                                      chofer,
                                    ),
                                    icon: Icon(
                                      lic.esVerificada
                                          ? Icons.verified_user_rounded
                                          : Icons.picture_as_pdf_outlined,
                                    ),
                                    label: Text(
                                      lic.tieneArchivo
                                          ? 'Revisar PDF'
                                          : 'Licencia',
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Editar ${chofer.nombre}',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => showChoferFormDialog(
                                      context,
                                      chofer: chofer,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Desactivar ${chofer.nombre}',
                                    icon: const Icon(Icons.person_off_outlined),
                                    onPressed: chofer.isActive
                                        ? () =>
                                              _desactivar(context, ref, chofer)
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
