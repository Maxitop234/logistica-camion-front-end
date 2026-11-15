import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../../core/widgets/error_retry.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';
import 'chofer_form_dialog.dart';

/// Mantenedor de choferes: listar, crear, editar y desactivar cuenta.
class ChoferesScreen extends ConsumerWidget {
  const ChoferesScreen({super.key});

  Future<void> _desactivar(
    BuildContext context,
    WidgetRef ref,
    Chofer chofer,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Desactivar chofer'),
        content: Text(
          '¿Desactivar la cuenta de ${chofer.nombre}? No podrá iniciar sesión.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
    if (confirmado != true) {
      return;
    }
    try {
      await ref.read(choferesProvider.notifier).desactivar(chofer.id);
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
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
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
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: Text(chofer.nombre),
                          subtitle: Text(
                            '${chofer.email} · Licencia ${chofer.licenciaClase} · '
                            '${!chofer.isActive
                                ? 'Cuenta inactiva'
                                : chofer.disponible
                                ? 'Disponible'
                                : 'No disponible'}'
                            '${chofer.camionPatente != null ? ' · Camión ${chofer.camionPatente}' : ''}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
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
                                    ? () => _desactivar(context, ref, chofer)
                                    : null,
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
