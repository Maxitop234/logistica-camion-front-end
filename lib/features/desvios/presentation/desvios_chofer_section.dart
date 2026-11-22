import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/desvios_notifiers.dart';
import '../data/desvios_repository.dart';
import '../domain/desvio.dart';
import 'mini_mapa_desvio.dart';

/// "Desvíos por revisar": el chofer ve dónde se salió de la ruta y, si quiere,
/// dice por qué. Nada es obligatorio: puede responder u omitir.
class DesviosChoferSection extends ConsumerWidget {
  const DesviosChoferSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desvios = ref.watch(desviosChoferProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const EcoHeroBanner(
          icon: Icons.u_turn_right_rounded,
          title: 'Desvíos por revisar',
          subtitle:
              'Estos son los tramos donde saliste de la ruta planificada. '
              'Contar el motivo es opcional y ayuda a mejorar las rutas.',
        ),
        const SizedBox(height: 16),
        desvios.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException
                ? e.message
                : 'No se pudieron cargar los desvíos.',
            onRetry: () => ref.invalidate(desviosChoferProvider),
          ),
          data: (List<DesvioRuta> lista) => lista.isEmpty
              ? const EcoCard(
                  child: Text(
                    'No tienes desvíos por revisar. ¡Buen trabajo!',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : Column(
                  children: <Widget>[
                    for (final DesvioRuta d in lista)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _TarjetaDesvio(
                          key: ValueKey<int>(d.id),
                          desvio: d,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _TarjetaDesvio extends ConsumerStatefulWidget {
  const _TarjetaDesvio({super.key, required this.desvio});

  final DesvioRuta desvio;

  @override
  ConsumerState<_TarjetaDesvio> createState() => _TarjetaDesvioState();
}

class _TarjetaDesvioState extends ConsumerState<_TarjetaDesvio> {
  MotivoDesvio? _motivo;
  final TextEditingController _texto = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar({required bool omitir}) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _enviando = true);
    try {
      await ref
          .read(desviosRepositoryProvider)
          .registrarMotivo(
            widget.desvio.id,
            motivo: omitir ? null : _motivo,
            texto: omitir ? null : _texto.text,
            omitir: omitir,
          );
      ref.invalidate(desviosChoferProvider);
      showEcoSnackBar(
        messenger,
        omitir ? 'Desvío omitido.' : '¡Gracias por contarnos el motivo!',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.desvio;
    final scheme = Theme.of(context).colorScheme;
    final puedeEnviar =
        !_enviando && (_motivo != null || _texto.text.trim().isNotEmpty);
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '${fechaCorta(d.inicio.toIso8601String())} · ${horaCorta(d.inicio)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          Text(
            '${d.distanciaM} m fuera de la ruta (hasta ${d.maxSeparacionM} m '
            'de distancia)',
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          MiniMapaDesvio(planificada: d.planificada, real: d.real),
          const SizedBox(height: 8),
          const LeyendaMiniMapa(),
          const SizedBox(height: 14),
          const Text(
            '¿Por qué tomaste otra calle? (opcional)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final MotivoDesvio m in MotivoDesvio.values)
                ChoiceChip(
                  label: Text(m.etiqueta, style: const TextStyle(fontSize: 16)),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 6,
                  ),
                  selected: _motivo == m,
                  onSelected: _enviando
                      ? null
                      : (bool v) => setState(() => _motivo = v ? m : null),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _texto,
            enabled: !_enviando,
            maxLength: 300,
            maxLines: 2,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(
              labelText: 'Comentario (opcional)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  textStyle: const TextStyle(fontSize: 17),
                ),
                onPressed: puedeEnviar ? () => _enviar(omitir: false) : null,
                child: const Text('Enviar motivo'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  textStyle: const TextStyle(fontSize: 17),
                ),
                onPressed: _enviando ? null : () => _enviar(omitir: true),
                child: const Text('Omitir'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
