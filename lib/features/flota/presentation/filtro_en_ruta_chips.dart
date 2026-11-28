import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/colores_chofer.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../application/filtro_en_ruta_notifier.dart';

/// Choferes con puntos en ruta, en orden estable: define su número y color.
List<AsignacionEnRuta> choferesEnRuta(List<PuntoReciclaje> puntos) {
  final porChofer = <int, AsignacionEnRuta>{};
  for (final PuntoReciclaje p in puntos) {
    final a = p.enRuta;
    if (a != null) {
      porChofer[a.choferId] = a;
    }
  }
  return porChofer.values.toList()..sort(
    (AsignacionEnRuta a, AsignacionEnRuta b) =>
        a.choferId.compareTo(b.choferId),
  );
}

/// Filtro «Puntos en ruta», que a la vez es la leyenda de colores por chofer.
class FiltroEnRutaChips extends ConsumerWidget {
  const FiltroEnRutaChips({super.key, required this.choferes});

  final List<AsignacionEnRuta> choferes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroEnRutaProvider);
    final notifier = ref.read(filtroEnRutaProvider.notifier);
    if (choferes.isEmpty && filtro.modo == ModoEnRuta.todos) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          const Text(
            'Puntos en ruta:',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          ChoiceChip(
            label: const Text('Mostrar todos'),
            selected: filtro.modo == ModoEnRuta.todos,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => notifier.todos(),
          ),
          ChoiceChip(
            label: const Text('Ocultar puntos en ruta'),
            selected: filtro.modo == ModoEnRuta.ocultar,
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onSelected: (_) => notifier.ocultar(),
          ),
          for (var i = 0; i < choferes.length; i++)
            FilterChip(
              avatar: CircleAvatar(
                backgroundColor: colorDeChofer(i),
                foregroundColor: Colors.white,
                child: Text('${i + 1}', style: const TextStyle(fontSize: 14)),
              ),
              label: Text('Solo la ruta de ${choferes[i].chofer}'),
              selected:
                  filtro.modo == ModoEnRuta.soloChoferes &&
                  filtro.choferIds.contains(choferes[i].choferId),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => notifier.alternarChofer(choferes[i].choferId),
            ),
        ],
      ),
    );
  }
}
