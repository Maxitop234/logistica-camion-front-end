import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../application/kpis_notifier.dart';
import '../domain/kpi_dashboard.dart';
import 'alertas_panel.dart';
import 'exportar_dialog.dart';
import 'kpi_card.dart';
import 'parametros_kpi_dialog.dart';
import '../../../core/format/zona_horaria.dart';

/// Sección "KPI" del administrador: Alertas plegables arriba, controles de
/// período/exportación/parámetros, franja de resumen de semáforo, pestañas por
/// categoría y grilla responsiva de tarjetas compactas desplegables.
class KpisSection extends ConsumerWidget {
  const KpisSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tablero = ref.watch(kpiDashboardProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
  bool _exportando = false;

  Future<void> _elegir({required bool inicio}) async {
    final f = ref.read(filtroKpiProvider);
    final hoy = hoyNegocio();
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

  Future<void> _exportar(List<IndicadorKpi> kpis) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final f = ref.read(filtroKpiProvider);
    final seleccion = await showExportarDialog(
      context,
      periodo:
          '${fechaCorta(fechaApi(f.fechaInicio))} al '
          '${fechaCorta(fechaApi(f.fechaFin))}',
      kpis: kpis,
    );
    if (seleccion == null || !mounted) {
      return;
    }
    setState(() => _exportando = true);
    try {
      final mensaje = await ref
          .read(kpiDashboardProvider.notifier)
          .exportar(seleccion);
      showEcoSnackBar(messenger, mensaje, zoom: zoom);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _exportando = false);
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Período y exportación',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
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
            alignment: WrapAlignment.center,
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
              FilledButton.tonalIcon(
                onPressed: !listo || _exportando
                    ? null
                    : () => _exportar(dashboard.kpis),
                icon: _exportando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded),
                label: const Text('Exportar'),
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

class _SeccionesKpi extends StatefulWidget {
  const _SeccionesKpi({required this.d});

  final KpiDashboard d;

  @override
  State<_SeccionesKpi> createState() => _SeccionesKpiState();
}

class _SeccionesKpiState extends State<_SeccionesKpi> {
  CategoriaKpi? _categoriaActiva;
  final Set<String> _abiertos = <String>{};

  List<IndicadorKpi> get _visibles => _categoriaActiva == null
      ? widget.d.kpis
      : widget.d.porCategoria(_categoriaActiva!);

  void _alternarTarjeta(String id) {
    setState(() {
      if (!_abiertos.remove(id)) {
        _abiertos.add(id);
      }
    });
  }

  void _alternarTodos(List<IndicadorKpi> visibles, bool todosAbiertos) {
    setState(() {
      if (todosAbiertos) {
        for (final IndicadorKpi k in visibles) {
          _abiertos.remove(k.id);
        }
      } else {
        for (final IndicadorKpi k in visibles) {
          _abiertos.add(k.id);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final scheme = Theme.of(context).colorScheme;
    if (d.kpis.isEmpty) {
      return const EcoCard(
        child: Text(
          'Aún no hay datos suficientes para este período',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      );
    }

    final visibles = _visibles;
    final todosAbiertos =
        visibles.isNotEmpty &&
        visibles.every((IndicadorKpi k) => _abiertos.contains(k.id));
    final categoriasVisibles = _categoriaActiva == null
        ? CategoriaKpi.values
        : <CategoriaKpi>[_categoriaActiva!];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 1. Franja de estado general (conteo por semáforo).
        _ResumenSemaforo(kpis: d.kpis),
        const SizedBox(height: 14),
        // 2. Pestañas de categoría + botón global Desplegar/Contraer todos.
        EcoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _TabCategoria(
                    etiqueta: 'Todos (${d.kpis.length})',
                    seleccionado: _categoriaActiva == null,
                    onTap: () => setState(() => _categoriaActiva = null),
                  ),
                  for (final CategoriaKpi cat in CategoriaKpi.values)
                    _TabCategoria(
                      etiqueta: '${cat.titulo} (${d.porCategoria(cat).length})',
                      seleccionado: _categoriaActiva == cat,
                      onTap: () => setState(() => _categoriaActiva = cat),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: visibles.isEmpty
                    ? null
                    : () => _alternarTodos(visibles, todosAbiertos),
                icon: Icon(
                  todosAbiertos
                      ? Icons.unfold_less_rounded
                      : Icons.unfold_more_rounded,
                ),
                label: Text(
                  todosAbiertos ? 'Contraer todos' : 'Desplegar todos',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // 3. Secciones con grilla adaptable + tarjetas abiertas a ancho completo.
        for (final CategoriaKpi cat in categoriasVisibles) ...<Widget>[
          if (d.porCategoria(cat).isNotEmpty) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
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
            _GrillaKpis(
              kpis: d.porCategoria(cat),
              abiertos: _abiertos,
              onToggle: _alternarTarjeta,
            ),
            const SizedBox(height: 16),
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

/// Franja superior con conteo por semáforo usando los mismos colores e íconos.
class _ResumenSemaforo extends StatelessWidget {
  const _ResumenSemaforo({required this.kpis});

  final List<IndicadorKpi> kpis;

  @override
  Widget build(BuildContext context) {
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Estado general (${kpis.length} indicadores)',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              for (final SemaforoKpi s in SemaforoKpi.values)
                SemaforoKpiBadge(
                  semaforo: s,
                  etiqueta:
                      '${kpis.where((IndicadorKpi k) => k.semaforo == s).length} · ${s.etiqueta}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabCategoria extends StatelessWidget {
  const _TabCategoria({
    required this.etiqueta,
    required this.seleccionado,
    required this.onTap,
  });

  final String etiqueta;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (seleccionado) {
      return FilledButton.tonal(onPressed: onTap, child: Text(etiqueta));
    }
    return OutlinedButton(onPressed: onTap, child: Text(etiqueta));
  }
}

/// Grilla responsiva (1 / 2 / 3 columnas según el ancho lógico disponible)
/// donde cada tarjeta abierta ocupa el ancho completo de su fila conservando el
/// orden exacto de los KPI.
class _GrillaKpis extends StatelessWidget {
  const _GrillaKpis({
    required this.kpis,
    required this.abiertos,
    required this.onToggle,
  });

  final List<IndicadorKpi> kpis;
  final Set<String> abiertos;
  final ValueChanged<String> onToggle;

  static const double _espacio = 14;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final columnas = EcoCardGrid.columnasPara(constraints.maxWidth);
        if (columnas == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _espacio,
            children: <Widget>[
              for (final IndicadorKpi k in kpis)
                KpiBusinessCard(
                  key: ValueKey<String>(k.id),
                  kpi: k,
                  expandido: abiertos.contains(k.id),
                  onToggle: () => onToggle(k.id),
                ),
            ],
          );
        }

        final filas = <Widget>[];
        final pendientes = <IndicadorKpi>[];

        void vaciarPendientes() {
          for (var i = 0; i < pendientes.length; i += columnas) {
            final fin = (i + columnas).clamp(0, pendientes.length);
            final lote = pendientes.sublist(i, fin);
            filas.add(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var c = 0; c < columnas; c++) ...<Widget>[
                      if (c > 0) const SizedBox(width: _espacio),
                      Expanded(
                        child: c < lote.length
                            ? KpiBusinessCard(
                                key: ValueKey<String>(lote[c].id),
                                kpi: lote[c],
                                expandido: false,
                                onToggle: () => onToggle(lote[c].id),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          pendientes.clear();
        }

        for (final IndicadorKpi k in kpis) {
          if (abiertos.contains(k.id)) {
            vaciarPendientes();
            filas.add(
              KpiBusinessCard(
                key: ValueKey<String>(k.id),
                kpi: k,
                expandido: true,
                onToggle: () => onToggle(k.id),
              ),
            );
          } else {
            pendientes.add(k);
          }
        }
        vaciarPendientes();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _espacio,
          children: filas,
        );
      },
    );
  }
}
