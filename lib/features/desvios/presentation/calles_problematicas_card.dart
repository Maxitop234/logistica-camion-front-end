import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../application/desvios_notifiers.dart';
import '../domain/desvio.dart';
import 'mini_mapa_desvio.dart';

/// Reporte del administrador: tramos con desvíos repetidos y sus motivos.
class CallesProblematicasCard extends ConsumerWidget {
  const CallesProblematicasCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final umbral = ref.watch(umbralCallesProvider);
    final calles = ref.watch(callesProblematicasProvider);
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Calles problemáticas',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Tramos donde los camiones se desviaron de la ruta planificada '
            'varias veces. Sirve para decidir qué calles revisar; OSRM '
            'público no permite excluirlas del cálculo.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              const Text('Mínimo de desvíos por tramo:'),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: <ButtonSegment<int>>[
                  for (final int n in <int>[2, 3, 5, 10])
                    ButtonSegment<int>(value: n, label: Text('$n')),
                ],
                selected: <int>{umbral},
                onSelectionChanged: (Set<int> s) =>
                    ref.read(umbralCallesProvider.notifier).cambiar(s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          calles.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException
                  ? e.message
                  : 'No se pudo cargar el reporte.',
              onRetry: () => ref.invalidate(callesProblematicasProvider),
            ),
            data: (List<CalleProblematica> lista) => lista.isEmpty
                ? Text(
                    'Ningún tramo alcanza $umbral desvíos.',
                    style: const TextStyle(fontSize: 16),
                  )
                : Column(
                    children: <Widget>[
                      for (final CalleProblematica c in lista)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _Tramo(calle: c),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Tramo extends StatelessWidget {
  const _Tramo({required this.calle});

  final CalleProblematica calle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${calle.cantidad} desvíos · ${calle.rutasDistintas} rutas · '
            '${calle.choferesDistintos} '
            '${calle.choferesDistintos == 1 ? 'chofer' : 'choferes'}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          Text(
            'Último: ${fechaCorta(calle.ultimaVez.toIso8601String())}',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              for (final MapEntry<MotivoDesvio, int> m in calle.motivos.entries)
                EcoInfoChip(
                  icon: Icons.feedback_outlined,
                  label: '${m.key.etiqueta}: ${m.value}',
                ),
              if (calle.sinMotivo > 0)
                EcoInfoChip(
                  icon: Icons.help_outline_rounded,
                  label: 'Sin motivo: ${calle.sinMotivo}',
                ),
            ],
          ),
          for (final String c in calle.comentarios)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('“$c”', style: const TextStyle(fontSize: 14)),
            ),
          const SizedBox(height: 10),
          MiniMapaDesvio(planificada: calle.planificada, real: calle.real),
          const SizedBox(height: 6),
          const LeyendaMiniMapa(),
        ],
      ),
    );
  }
}
