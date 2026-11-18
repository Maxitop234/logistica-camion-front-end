import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_charts.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../application/alertas_notifier.dart';
import '../application/kpis_notifier.dart';
import '../data/kpis_repository.dart';
import '../domain/kpi_dashboard.dart';
import 'alertas_panel.dart';

/// Sección "KPI" del administrador: filtros, exportación y los seis
/// indicadores de gestión con sus gráficos.
class KpisSection extends ConsumerWidget {
  const KpisSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tablero = ref.watch(kpiDashboardProvider);
    final conAlertas = ref.watch(alertasVisiblesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _FiltrosKpi(),
        const SizedBox(height: 16),
        if (conAlertas) ...<Widget>[
          const AlertasPanel(),
          const SizedBox(height: 16),
        ],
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
          data: (ConOrigen<KpiDashboard> t) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[_GrillaKpi(d: t.datos)],
          ),
        ),
      ],
    );
  }
}

class _FiltrosKpi extends ConsumerStatefulWidget {
  const _FiltrosKpi();

  @override
  ConsumerState<_FiltrosKpi> createState() => _FiltrosKpiState();
}

class _FiltrosKpiState extends ConsumerState<_FiltrosKpi> {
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
    final listo = ref.watch(kpiDashboardProvider).hasValue;
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Periodo',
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
          const SizedBox(height: 20),
          const SelectorKpis(),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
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
                      : const Icon(Icons.download_rounded),
                  label: Text('Exportar ${formato.etiqueta}'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interruptores para elegir qué indicadores se muestran.
class SelectorKpis extends ConsumerWidget {
  const SelectorKpis({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visibles = ref.watch(kpisVisiblesProvider);
    final notifier = ref.read(kpisVisiblesProvider.notifier);
    final conAlertas = ref.watch(alertasVisiblesProvider);
    final todo = conAlertas && visibles.length == KpiId.values.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              'Qué mostrar (${visibles.length} de ${KpiId.values.length} indicadores)',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (!todo)
              TextButton(
                onPressed: () {
                  notifier.mostrarTodos();
                  if (!conAlertas) {
                    ref.read(alertasVisiblesProvider.notifier).alternar();
                  }
                },
                child: const Text('Mostrar todo'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilterChip(
              label: const Text('Alertas y recomendaciones'),
              selected: conAlertas,
              onSelected: (_) =>
                  ref.read(alertasVisiblesProvider.notifier).alternar(),
            ),
            for (final KpiId k in KpiId.values)
              FilterChip(
                label: Text('${k.codigo} · ${k.nombreCorto}'),
                selected: visibles.contains(k),
                onSelected: (_) => notifier.alternar(k),
              ),
          ],
        ),
      ],
    );
  }
}

/// Tarjetas de los KPI visibles: dos columnas en pantallas anchas, una en
/// celular.
class _GrillaKpi extends ConsumerWidget {
  const _GrillaKpi({required this.d});

  final KpiDashboard d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visibles = ref.watch(kpisVisiblesProvider);
    final tarjetas = <Widget>[
      for (final KpiId k in KpiId.values)
        if (visibles.contains(k))
          switch (k) {
            KpiId.kpi01 => _Kpi01Card(k: d.kpi01),
            KpiId.kpi02 => _Kpi02Card(k: d.kpi02),
            KpiId.kpi03 => _Kpi03Card(k: d.kpi03),
            KpiId.kpi04 => _Kpi04Card(k: d.kpi04),
            KpiId.kpi05 => _Kpi05Card(k: d.kpi05),
            KpiId.kpi06 => _Kpi06Card(k: d.kpi06),
          },
    ];
    if (tarjetas.isEmpty) {
      return EcoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('No hay indicadores seleccionados.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: ref.read(kpisVisiblesProvider.notifier).mostrarTodos,
              child: const Text('Mostrar todos'),
            ),
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        if (c.maxWidth < 900) {
          return Column(
            children: <Widget>[
              for (final Widget t in tarjetas) ...<Widget>[
                t,
                const SizedBox(height: 16),
              ],
            ],
          );
        }
        final ancho = (c.maxWidth - 16) / 2;
        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: <Widget>[
            for (final Widget t in tarjetas) SizedBox(width: ancho, child: t),
          ],
        );
      },
    );
  }
}

/// Estado del indicador frente a su objetivo: cumple (true), no cumple
/// (false) o informativo (null).
class _Estado {
  const _Estado(this.texto, this.cumple);

  final String texto;
  final bool? cumple;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.codigo,
    required this.titulo,
    required this.objetivo,
    required this.valor,
    required this.valorDetalle,
    required this.estado,
    required this.child,
  });

  final String codigo;
  final String titulo;
  final String objetivo;
  final String valor;
  final String valorDetalle;
  final _Estado estado;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            codigo,
            style: textos.labelLarge?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            titulo,
            style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Objetivo: $objetivo',
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Text(
            valor,
            style: textos.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            valorDetalle,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          if (estado.cumple == null)
            EcoInfoChip(icon: Icons.info_outline_rounded, label: estado.texto)
          else
            EcoStatusBadge(label: estado.texto, ok: estado.cumple!),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _Subtitulo extends StatelessWidget {
  const _Subtitulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(texto, style: const TextStyle(fontWeight: FontWeight.w800)),
  );
}

String _porcentaje(double v) => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(0)} %';

class _Kpi01Card extends StatelessWidget {
  const _Kpi01Card({required this.k});

  final Kpi01 k;

  @override
  Widget build(BuildContext context) {
    final v = k.variacionLineaBase;
    String formato(ItemKpi i) =>
        '${minutosTexto(i.valor)}${i.cantidad == null ? '' : ' · ${i.cantidad} rutas'}';
    return _KpiCard(
      codigo: 'KPI-01',
      titulo: 'Tiempo promedio de ruta por chofer y camión',
      objetivo:
          'reducirlo progresivamente respecto a la línea base del primer mes.',
      valor: minutosTexto(k.promedioMin),
      valorDetalle: k.lineaBaseMin == null
          ? 'Promedio general del periodo'
          : 'Promedio general · línea base ${minutosTexto(k.lineaBaseMin!)}',
      estado: v == null
          ? const _Estado('Sin línea base registrada', null)
          : _Estado('${_porcentaje(v)} respecto a la línea base', v <= 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Subtitulo('Por chofer'),
          BarrasHorizontales(items: k.porChofer, formato: formato),
          const SizedBox(height: 18),
          const _Subtitulo('Por camión'),
          BarrasHorizontales(items: k.porCamion, formato: formato),
        ],
      ),
    );
  }
}

class _Kpi02Card extends StatelessWidget {
  const _Kpi02Card({required this.k});

  final Kpi02 k;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final n = k.tramosAnomalos.length;
    return _KpiCard(
      codigo: 'KPI-02',
      titulo: 'Tiempo promedio entre puntos de recolección',
      objetivo:
          'identificar tramos con demoras anómalas para mejorar la '
          'planificación de rutas futuras.',
      valor: '${decimal(k.promedioMin)} min',
      valorDetalle: 'Entre una parada y la siguiente',
      estado: _Estado(
        n == 0
            ? 'Sin tramos sobre ${minutosTexto(k.umbralMin)}'
            : '$n tramo(s) sobre ${minutosTexto(k.umbralMin)}',
        n == 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Subtitulo('Tramos con demora anómala'),
          if (n == 0)
            const Text('No hubo tramos anómalos en el periodo.')
          else
            for (final TramoAnomalo t in k.tramosAnomalos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.warning_amber_rounded, color: scheme.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'De ${t.desde} a ${t.hasta}\n'
                        'Ruta #${t.rutaId} · ${minutosTexto(t.minutos)}',
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Kpi03Card extends StatelessWidget {
  const _Kpi03Card({required this.k});

  final Kpi03 k;

  @override
  Widget build(BuildContext context) {
    final v = k.variacion;
    return _KpiCard(
      codigo: 'KPI-03',
      titulo: 'Cantidad de puntos vaciados por periodo',
      objetivo:
          'mantener o aumentar los puntos atendidos respecto al periodo '
          'anterior.',
      valor: '${k.total}',
      valorDetalle: k.anterior == null
          ? 'Puntos vaciados en el periodo'
          : 'Puntos vaciados · periodo anterior: ${k.anterior}',
      estado: v == null
          ? const _Estado('Sin periodo anterior para comparar', null)
          : _Estado('${_porcentaje(v)} vs periodo anterior', v >= 0),
      child: BarrasVerticales(
        items: k.series,
        formato: (double v) => v.round().toString(),
      ),
    );
  }
}

class _Kpi04Card extends StatelessWidget {
  const _Kpi04Card({required this.k});

  final Kpi04 k;

  @override
  Widget build(BuildContext context) {
    final mejor = k.choferes.isEmpty ? null : k.choferes.first;
    String formato(ItemKpi i) => '${i.valor.round()} puntos';
    return _KpiCard(
      codigo: 'KPI-04',
      titulo: 'Chofer y camión con mayor y menor cantidad de puntos atendidos',
      objetivo:
          'apoyar decisiones de asignación de rutas y evaluación de '
          'desempeño.',
      valor: mejor == null ? '—' : mejor.etiqueta,
      valorDetalle: mejor == null
          ? 'Sin datos en el periodo'
          : 'Chofer con más puntos atendidos (${mejor.valor.round()})',
      estado: const _Estado('Ranking de mayor a menor', null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Subtitulo('Choferes'),
          BarrasHorizontales(
            items: k.choferes,
            formato: formato,
            destacarExtremos: true,
          ),
          const SizedBox(height: 18),
          const _Subtitulo('Camiones'),
          BarrasHorizontales(
            items: k.camiones,
            formato: formato,
            destacarExtremos: true,
          ),
        ],
      ),
    );
  }
}

class _Kpi05Card extends StatelessWidget {
  const _Kpi05Card({required this.k});

  final Kpi05 k;

  @override
  Widget build(BuildContext context) {
    final d = k.desviacionPromedioMin;
    String signo(double v) =>
        '${v > 0 ? '+' : ''}${decimal(v)} min${v > 0
            ? ' (tarde)'
            : v < 0
            ? ' (antes)'
            : ''}';
    final dentro = k.dentroDelRango;
    return _KpiCard(
      codigo: 'KPI-05',
      titulo: 'Desviación entre tiempo estimado y real de paso por punto',
      objetivo:
          'mantenerla dentro de un rango aceptable (a definir con la '
          'empresa) para confiar en las rutas generadas.',
      valor: signo(d),
      valorDetalle: 'Promedio de hora real menos hora estimada',
      estado: dentro == null
          ? const _Estado('Rango aceptable por definir con la empresa', null)
          : _Estado(
              dentro
                  ? 'Dentro del rango (±${minutosTexto(k.rangoAceptableMin!)})'
                  : 'Fuera del rango (±${minutosTexto(k.rangoAceptableMin!)})',
              dentro,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _Subtitulo('Por ruta'),
          BarrasHorizontales(
            items: k.porRuta,
            formato: (ItemKpi i) => signo(i.valor),
          ),
        ],
      ),
    );
  }
}

class _Kpi06Card extends StatelessWidget {
  const _Kpi06Card({required this.k});

  final Kpi06 k;

  @override
  Widget build(BuildContext context) {
    return _KpiCard(
      codigo: 'KPI-06',
      titulo: 'Porcentaje de puntos excluidos por estado "no listo"',
      objetivo:
          'evidenciar el ahorro de desplazamientos frente a la ruta fija '
          'anterior.',
      valor: '${decimal(k.porcentaje)} %',
      valorDetalle: '${k.excluidos} de ${k.evaluados} puntos evaluados',
      estado: _Estado(
        '${k.excluidos} visitas evitadas frente a la ruta fija',
        k.excluidos > 0,
      ),
      child: BarrasVerticales(
        items: k.series,
        formato: (double v) => '${v.round()} %',
      ),
    );
  }
}
