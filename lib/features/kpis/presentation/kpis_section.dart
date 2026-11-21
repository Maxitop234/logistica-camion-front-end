import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../application/kpis_notifier.dart';
import '../data/kpis_repository.dart';
import '../domain/kpi_dashboard.dart';
import 'alertas_panel.dart';
import 'kpi_card.dart';
import 'parametros_kpi_dialog.dart';

/// Sección "KPI" del administrador: Alertas y recomendaciones arriba, controles
/// de período/exportación/parámetros y los 11 KPI agrupados en 4 categorías.
class KpisSection extends ConsumerWidget {
  const KpisSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tablero = ref.watch(kpiDashboardProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const AlertasPanel(),
        const SizedBox(height: 16),
        const _ControlesKpi(),
        const SizedBox(height: 16),
        tablero.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException
                ? e.message
                : 'No se pudieron cargar los indicadores.',
            onRetry: () => ref.invalidate(kpiDashboardProvider),
          ),
          data: (ConOrigen<KpiDashboard> t) => _SeccionesKpi(d: t.datos),
        ),
      ],
    );
  }
}

class _ControlesKpi extends ConsumerStatefulWidget {
  const _ControlesKpi();

  @override
  ConsumerState<_ControlesKpi> createState() => _ControlesKpiState();
}

class _ControlesKpiState extends ConsumerState<_ControlesKpi> {
  FormatoReporte? _exportando;

  Future<void> _elegir({required bool inicio}) async {
    final f = ref.read(filtroKpiProvider);
    final hoy = DateTime.now();
    final elegida = await showEcoDatePicker(
      context: context,
      initialDate: inicio ? f.fechaInicio : f.fechaFin,
      firstDate: DateTime(hoy.year - 5),
      lastDate: DateTime(hoy.year, hoy.month, hoy.day),
    );
    if (elegida == null) {
      return;
    }
    final notifier = ref.read(filtroKpiProvider.notifier);
    if (inicio) {
      notifier.rango(inicio: elegida);
    } else {
      notifier.rango(fin: elegida);
    }
  }

  Future<void> _exportar(FormatoReporte formato) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _exportando = formato);
    try {
      final mensaje = await ref
          .read(kpiDashboardProvider.notifier)
          .exportar(formato);
      showEcoSnackBar(messenger, mensaje, zoom: zoom);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _exportando = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(filtroKpiProvider);
    final dashboardAsync = ref.watch(kpiDashboardProvider);
    final dashboard = dashboardAsync.value?.datos;
    final listo = dashboard != null;
    final eco = context.eco;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Período y exportación',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () => _elegir(inicio: true),
                icon: const Icon(Icons.event_rounded),
                label: Text('Desde ${fechaCorta(fechaApi(f.fechaInicio))}'),
              ),
              OutlinedButton.icon(
                onPressed: () => _elegir(inicio: false),
                icon: const Icon(Icons.event_rounded),
                label: Text('Hasta ${fechaCorta(fechaApi(f.fechaFin))}'),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: EcoSelectField<Agrupacion>(
                  label: 'Agrupar por',
                  value: f.agrupacion,
                  options: <Agrupacion, String>{
                    for (final Agrupacion a in Agrupacion.values) a: a.etiqueta,
                  },
                  onChanged: ref.read(filtroKpiProvider.notifier).agrupacion,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: !listo || dashboard.parametros.isEmpty
                    ? null
                    : () => showParametrosKpiDialog(
                        context,
                        parametros: dashboard.parametros,
                      ),
                icon: const Icon(Icons.tune_rounded),
                label: const Text('Parámetros generales'),
              ),
              for (final FormatoReporte formato in FormatoReporte.values)
                FilledButton.tonalIcon(
                  onPressed: !listo || _exportando != null
                      ? null
                      : () => _exportar(formato),
                  icon: _exportando == formato
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          formato == FormatoReporte.pdf
                              ? Icons.picture_as_pdf_outlined
                              : Icons.table_view_outlined,
                        ),
                  label: Text('Exportar ${formato.etiqueta}'),
                ),
            ],
          ),
          if (dashboard != null &&
              dashboard.tieneValoresReferencia) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: eco.pendienteContenedor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    color: eco.onPendienteContenedor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Algunos cálculos usan valores de referencia (combustible, '
                      'jornada o arriendo). Puedes cargar los valores reales de '
                      'Terranova en «Parámetros generales».',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: eco.onPendienteContenedor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SeccionesKpi extends StatelessWidget {
  const _SeccionesKpi({required this.d});

  final KpiDashboard d;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (d.kpis.isEmpty) {
      return const EcoCard(
        child: Text(
          'Aún no hay datos suficientes para este período',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final CategoriaKpi cat in CategoriaKpi.values) ...<Widget>[
          if (d.porCategoria(cat).isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 10),
              child: Row(
                children: <Widget>[
                  Icon(_iconoCategoria(cat), color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cat.titulo,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            for (final IndicadorKpi k in d.porCategoria(cat)) ...<Widget>[
              KpiBusinessCard(kpi: k),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  IconData _iconoCategoria(CategoriaKpi cat) => switch (cat) {
    CategoriaKpi.costos => Icons.payments_outlined,
    CategoriaKpi.nivelServicio => Icons.verified_outlined,
    CategoriaKpi.operacion => Icons.route_outlined,
    CategoriaKpi.choferes => Icons.badge_outlined,
  };
}
