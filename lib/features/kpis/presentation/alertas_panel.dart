import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../rutas/data/rutas_repository.dart';
import '../application/alertas_notifier.dart';
import '../domain/alerta_kpi.dart';

/// Colores (fondo / texto / ícono) de una prioridad, todos del tema.
({Color fondo, Color texto, Color icono}) _colores(
  BuildContext context,
  Severidad s,
) {
  final scheme = Theme.of(context).colorScheme;
  final eco = context.eco;
  return switch (s) {
    Severidad.alta => (
      fondo: scheme.errorContainer,
      texto: scheme.onErrorContainer,
      icono: scheme.error,
    ),
    Severidad.media => (
      fondo: eco.pendienteContenedor,
      texto: eco.onPendienteContenedor,
      icono: eco.pendiente,
    ),
    Severidad.baja => (
      fondo: scheme.secondaryContainer,
      texto: scheme.onSecondaryContainer,
      icono: scheme.secondary,
    ),
  };
}

IconData _icono(Severidad s) => switch (s) {
  Severidad.alta => Icons.error_outline_rounded,
  Severidad.media => Icons.warning_amber_rounded,
  Severidad.baja => Icons.info_outline_rounded,
};

/// Panel "Alertas y recomendaciones": los indicadores convertidos en
/// acciones sugeridas, agrupados por tema. Cada alerta se puede marcar como
/// revisada (queda oculta en este equipo).
class AlertasPanel extends ConsumerStatefulWidget {
  const AlertasPanel({super.key});

  @override
  ConsumerState<AlertasPanel> createState() => _AlertasPanelState();
}

class _AlertasPanelState extends ConsumerState<AlertasPanel> {
  bool _verRevisadas = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final alertas = ref.watch(alertasProvider);
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.notifications_active_outlined, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Alertas y recomendaciones',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Lo que los indicadores sugieren hacer. El servidor calcula las '
            'reglas; tú decides si aplicarlas.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          alertas.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException
                  ? e.message
                  : 'No se pudieron cargar las alertas.',
              onRetry: () => ref.invalidate(alertasProvider),
            ),
            data: _contenido,
          ),
        ],
      ),
    );
  }

  Widget _contenido(ConOrigen<List<AlertaKpi>> r) {
    final revisadas = ref.watch(alertasRevisadasProvider);
    final pendientes = <AlertaKpi>[
      for (final AlertaKpi a in r.datos)
        if (!revisadas.contains(a.id)) a,
    ];
    final yaRevisadas = <AlertaKpi>[
      for (final AlertaKpi a in r.datos)
        if (revisadas.contains(a.id)) a,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final Severidad s in Severidad.values)
              if (pendientes.any((AlertaKpi a) => a.severidad == s))
                _Prioridad(
                  severidad: s,
                  texto:
                      '${pendientes.where((AlertaKpi a) => a.severidad == s).length}'
                      ' · ${s.etiqueta}',
                ),
          ],
        ),
        if (pendientes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No hay alertas pendientes en el periodo.'),
          ),
        for (final CategoriaAlerta c in CategoriaAlerta.values)
          if (pendientes.any((AlertaKpi a) => a.tipo.categoria == c))
            _Grupo(
              categoria: c,
              alertas: <AlertaKpi>[
                for (final AlertaKpi a in pendientes)
                  if (a.tipo.categoria == c) a,
              ],
            ),
        if (yaRevisadas.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text('${yaRevisadas.length} revisada(s)'),
              TextButton(
                onPressed: () => setState(() => _verRevisadas = !_verRevisadas),
                child: Text(
                  _verRevisadas ? 'Ocultar revisadas' : 'Ver revisadas',
                ),
              ),
              TextButton(
                onPressed: () {
                  ref.read(alertasRevisadasProvider.notifier).restaurarTodas();
                  setState(() => _verRevisadas = false);
                },
                child: const Text('Restaurar'),
              ),
            ],
          ),
          if (_verRevisadas)
            for (final AlertaKpi a in yaRevisadas)
              _AlertaTile(alerta: a, revisada: true),
        ],
      ],
    );
  }
}

class _Prioridad extends StatelessWidget {
  const _Prioridad({required this.severidad, required this.texto});

  final Severidad severidad;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = _colores(context, severidad);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: c.texto,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.categoria, required this.alertas});

  final CategoriaAlerta categoria;
  final List<AlertaKpi> alertas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            categoria.titulo,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            categoria.descripcion,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          for (final AlertaKpi a in alertas) _AlertaTile(alerta: a),
        ],
      ),
    );
  }
}

class _AlertaTile extends ConsumerWidget {
  const _AlertaTile({required this.alerta, this.revisada = false});

  final AlertaKpi alerta;
  final bool revisada;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final c = _colores(context, alerta.severidad);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
          border: Border(left: BorderSide(color: c.icono, width: 4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              revisada
                  ? Icons.check_circle_outline_rounded
                  : _icono(alerta.severidad),
              color: revisada ? scheme.onSurfaceVariant : c.icono,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    alerta.titulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      _Prioridad(
                        severidad: alerta.severidad,
                        texto: alerta.severidad.etiqueta,
                      ),
                      if (alerta.kpi != null)
                        EcoInfoChip(
                          icon: Icons.insights_rounded,
                          label: alerta.kpi!,
                        ),
                    ],
                  ),
                  if (alerta.detalle.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(alerta.detalle),
                  ],
                  if (alerta.recomendacion.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          const TextSpan(
                            text: 'Recomendación: ',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(text: alerta.recomendacion),
                        ],
                      ),
                    ),
                  ],
                  if (!revisada) ...<Widget>[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(alertasRevisadasProvider.notifier)
                          .marcar(alerta.id),
                      icon: const Icon(Icons.done_rounded),
                      label: const Text('Marcar como revisada'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
