import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../../core/widgets/error_retry.dart';
import '../application/camiones_notifier.dart';
import '../domain/camion.dart';
import 'camion_form_dialog.dart';

/// Mantenedor de camiones: listar, crear, editar y desactivar.
class CamionesScreen extends ConsumerWidget {
  const CamionesScreen({super.key});

  Future<void> _desactivar(
    BuildContext context,
    WidgetRef ref,
    Camion camion,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Desactivar camión'),
        content: Text('¿Desactivar el camión ${camion.patente}?'),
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
      await ref.read(camionesProvider.notifier).desactivar(camion.id);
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
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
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
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: lista.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int i) {
                      final camion = lista[i];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.local_shipping_outlined),
                          title: Text(
                            '${camion.patente} · ${camion.marca} ${camion.modelo} (${camion.anio})',
                          ),
                          subtitle: Text(
                            '${estadosOperativos[camion.estadoOperativo]} · '
                            '${camion.capacidadKg.toStringAsFixed(0)} kg · '
                            'Chofer: ${camion.choferNombre ?? 'sin asignar'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              IconButton(
                                tooltip: 'Editar ${camion.patente}',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => showCamionFormDialog(
                                  context,
                                  camion: camion,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Desactivar ${camion.patente}',
                                icon: const Icon(Icons.block),
                                onPressed: camion.estadoOperativo == 'inactivo'
                                    ? null
                                    : () => _desactivar(context, ref, camion),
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
