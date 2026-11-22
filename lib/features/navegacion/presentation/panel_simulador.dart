import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/simulador_notifier.dart';

/// Qué hace el próximo toque en el mapa.
enum ToqueMapa { ninguno, fijarPosicion, forzarDesvio }

/// Panel "Simular ubicación" (solo modo demo): poner el camión en la planta o
/// donde se toque, forzar un desvío y simular el recorrido a x1, x5 o x20.
class PanelSimulador extends ConsumerWidget {
  const PanelSimulador({
    super.key,
    required this.toque,
    required this.onToque,
    required this.hayTramo,
  });

  final ToqueMapa toque;
  final ValueChanged<ToqueMapa> onToque;
  final bool hayTramo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final sim = ref.watch(simuladorUbicacionProvider);
    final notifier = ref.read(simuladorUbicacionProvider.notifier);
    final estilo = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
    return Material(
      color: scheme.surface,
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Simular ubicación (demostración)',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  style: estilo,
                  onPressed: notifier.colocarEnPlanta,
                  icon: const Icon(Icons.factory_rounded),
                  label: const Text('Planta Terranova'),
                ),
                _Toque(
                  activo: toque == ToqueMapa.fijarPosicion,
                  icono: Icons.touch_app_rounded,
                  texto: 'Fijar en el mapa',
                  estilo: estilo,
                  onTap: () => onToque(
                    toque == ToqueMapa.fijarPosicion
                        ? ToqueMapa.ninguno
                        : ToqueMapa.fijarPosicion,
                  ),
                ),
                _Toque(
                  activo: toque == ToqueMapa.forzarDesvio,
                  icono: Icons.u_turn_right_rounded,
                  texto: 'Forzar desvío',
                  estilo: estilo,
                  onTap: () => onToque(
                    toque == ToqueMapa.forzarDesvio
                        ? ToqueMapa.ninguno
                        : ToqueMapa.forzarDesvio,
                  ),
                ),
              ],
            ),
            if (toque != ToqueMapa.ninguno) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                toque == ToqueMapa.fijarPosicion
                    ? 'Toca el mapa para poner el camión ahí.'
                    : 'Toca un punto alejado de la ruta (más de 60 m) para '
                          'provocar un desvío y ver el recálculo.',
                style: TextStyle(color: scheme.primary, fontSize: 14),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: hayTramo ? notifier.alternarRecorrido : null,
                  icon: Icon(
                    sim.recorriendo
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    sim.recorriendo ? 'Pausar recorrido' : 'Simular recorrido',
                  ),
                ),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<int>>[
                    for (final int v in velocidadesSimulador)
                      ButtonSegment<int>(value: v, label: Text('x$v')),
                  ],
                  selected: <int>{sim.velocidad},
                  onSelectionChanged: (Set<int> s) =>
                      notifier.cambiarVelocidad(s.first),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Toque extends StatelessWidget {
  const _Toque({
    required this.activo,
    required this.icono,
    required this.texto,
    required this.estilo,
    required this.onTap,
  });

  final bool activo;
  final IconData icono;
  final String texto;
  final ButtonStyle estilo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      style: estilo.copyWith(
        backgroundColor: WidgetStatePropertyAll<Color?>(
          activo ? scheme.primaryContainer : null,
        ),
      ),
      onPressed: onTap,
      icon: Icon(icono),
      label: Text(texto),
    );
  }
}
