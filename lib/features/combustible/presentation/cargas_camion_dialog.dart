import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../licencia/domain/licencia_chofer.dart' show fechaHoraLocal;
import '../data/combustible_repository.dart';
import '../domain/carga_combustible.dart';

/// Cargas de combustible de un camión (panel del administrador).
Future<void> showCargasCamionDialog(
  BuildContext context, {
  required int camionId,
  required String patente,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) =>
      _CargasDialog(camionId: camionId, patente: patente),
);

final _cargasCamionProvider = FutureProvider.autoDispose
    .family<List<CargaCombustible>, int>(
      (Ref ref, int camionId) =>
          ref.watch(combustibleRepositoryProvider).porCamion(camionId),
    );

class _CargasDialog extends ConsumerWidget {
  const _CargasDialog({required this.camionId, required this.patente});

  final int camionId;
  final String patente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cargas = ref.watch(_cargasCamionProvider(camionId));
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      title: Text('Combustible · $patente'),
      content: SizedBox(
        width: 480,
        child: cargas.when(
          loading: () => const SizedBox(
            height: 80,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException ? e.message : mensajeErrorGeneral,
            onRetry: () => ref.invalidate(_cargasCamionProvider(camionId)),
          ),
          data: (List<CargaCombustible> lista) => lista.isEmpty
              ? const Text('Este camión no tiene cargas registradas.')
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (final CargaCombustible c in lista)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.local_gas_station_outlined),
                          title: Text(
                            '\$${c.monto} · '
                            '${c.litros.toStringAsFixed(1)} L · '
                            '${c.tipoEtiqueta}',
                          ),
                          subtitle: Text(
                            '${fechaHoraLocal(c.cargadaEn)} · '
                            '\$${c.precioLitro.toStringAsFixed(0)}/L'
                            '${c.chofer == null ? '' : ' · ${c.chofer}'}',
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
