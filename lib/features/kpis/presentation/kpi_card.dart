import 'package:flutter/material.dart';

import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_charts.dart';
import '../domain/kpi_dashboard.dart';

/// Tarjeta estructurada para cada uno de los 11 KPI de negocio.
class KpiBusinessCard extends StatefulWidget {
  const KpiBusinessCard({super.key, required this.kpi});

  final IndicadorKpi kpi;

  @override
  State<KpiBusinessCard> createState() => _KpiBusinessCardState();
}

class _KpiBusinessCardState extends State<KpiBusinessCard> {
  VistaKpi? _vista;

  @override
  void didUpdateWidget(covariant KpiBusinessCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disponibles = widget.kpi.vistasConContenido;
    if (_vista != null && !disponibles.contains(_vista)) {
      _vista = disponibles.isEmpty ? null : disponibles.first;
    }
  }

  VistaKpi? get _vistaActiva {
    final disponibles = widget.kpi.vistasConContenido;
    if (disponibles.isEmpty) {
      return null;
    }
    if (_vista != null && disponibles.contains(_vista)) {
      return _vista;
    }
    return disponibles.first;
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kpi;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final vistas = k.vistasConContenido;
    final vistaActual = _vistaActiva;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Cabecera: código, título, marca de proyección y semáforo (color + ícono).
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  k.id,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
              if (k.esProyeccion)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: eco.infoContenedor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.auto_graph_rounded,
                        size: 16,
                        color: eco.onInfoContenedor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Proyección',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: eco.onInfoContenedor,
                        ),
                      ),
                    ],
                  ),
                ),
              _SemaforoBadge(semaforo: k.semaforo),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            k.titulo,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (k.sinDatosSuficientes) ...<Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.hourglass_empty_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          k.mensajeSinDatos,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Meta: ${k.meta}',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            // Valor principal + Meta + Tendencia contra período anterior.
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  k.valorFormateado ?? '—',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: scheme.primary,
                  ),
                ),
                EcoInfoChip(
                  icon: Icons.flag_outlined,
                  label: 'Meta: ${k.meta}',
                ),
                if (k.tendenciaPct != null)
                  _TendenciaChip(
                    tendenciaPct: k.tendenciaPct!,
                    positiva: k.tendenciaPositiva,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              k.interpretacion,
              style: const TextStyle(fontSize: 15, height: 1.35),
            ),
            if (vistas.isNotEmpty) ...<Widget>[
              const SizedBox(height: 14),
              if (vistas.length > 1) ...<Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final VistaKpi v in vistas)
                      if (v == vistaActual)
                        FilledButton.tonal(
                          onPressed: () => setState(() => _vista = v),
                          child: Text(v.etiqueta),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => setState(() => _vista = v),
                          child: Text(v.etiqueta),
                        ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              switch (vistaActual!) {
                VistaKpi.linea => GraficoLinea(
                  items: k.seriesLinea,
                  formato: (double v) => _formatearNumero(v, k.unidad),
                  referencia: k.metaNumerica,
                  referenciaEtiqueta: 'Meta: ${k.meta}',
                ),
                VistaKpi.barras => BarrasHorizontales(
                  items: k.comparacionBarras,
                  formato: (ItemKpi i) =>
                      _formatearNumero(
                        i.valor,
                        i.unidad.isNotEmpty ? i.unidad : k.unidad,
                      ) +
                      (i.detalle != null && i.detalle!.isNotEmpty
                          ? ' · ${i.detalle}'
                          : ''),
                ),
                VistaKpi.tabla => _TablaDetalleKpi(tabla: k.tabla),
              },
            ],
          ],
          const SizedBox(height: 14),
          // Sección «Cómo se calcula».
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Cómo se calcula',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  k.comoSeCalcula,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          // Desplegable «Métricas usadas» cerrado por defecto.
          if (k.metricasUsadas.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 6, bottom: 4),
                initiallyExpanded: false,
                title: Text(
                  'Métricas usadas (${k.metricasUsadas.length})',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                children: <Widget>[
                  for (final MetricaBaseKpi m in k.metricasUsadas)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  m.nombre,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  m.valor,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.primary,
                                  ),
                                ),
                                if (m.esReferencia)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: eco.pendienteContenedor,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Valor de referencia',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: eco.onPendienteContenedor,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (m.serie.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 8),
                              BarrasHorizontales(
                                items: m.serie,
                                formato: (ItemKpi i) => _formatearNumero(
                                  i.valor,
                                  i.unidad.isNotEmpty ? i.unidad : m.unidad,
                                ),
                              ),
                            ],
                          ],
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

  String _formatearNumero(double v, String unidad) {
    final abs = v.abs();
    final numero = (unidad == r'$' || unidad == r'$/punto' || abs >= 1000)
        ? v.round().toString()
        : (v == v.roundToDouble()
              ? v.toStringAsFixed(0)
              : v.toStringAsFixed(1));
    if (unidad == r'$') {
      return '\$$numero';
    }
    if (unidad == r'$/punto') {
      return '\$$numero';
    }
    return unidad.isEmpty ? numero : '$numero $unidad';
  }
}

class _SemaforoBadge extends StatelessWidget {
  const _SemaforoBadge({required this.semaforo});

  final SemaforoKpi semaforo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final (Color fondo, Color texto, IconData icono) = switch (semaforo) {
      SemaforoKpi.cumple => (
        eco.exitoContenedor,
        eco.onExitoContenedor,
        Icons.check_circle_outline_rounded,
      ),
      SemaforoKpi.cerca => (
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.warning_amber_rounded,
      ),
      SemaforoKpi.noCumple => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.cancel_outlined,
      ),
      SemaforoKpi.sinDatos => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.remove_circle_outline_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 16, color: texto),
          const SizedBox(width: 5),
          Text(
            semaforo.etiqueta,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: texto,
            ),
          ),
        ],
      ),
    );
  }
}

class _TendenciaChip extends StatelessWidget {
  const _TendenciaChip({required this.tendenciaPct, required this.positiva});

  final double tendenciaPct;
  final bool? positiva;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final esSubida = tendenciaPct > 0;
    final signo = esSubida ? '+' : '';
    final (Color fondo, Color texto) = switch (positiva) {
      true => (eco.exitoContenedor, eco.onExitoContenedor),
      false => (scheme.errorContainer, scheme.onErrorContainer),
      null => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            esSubida
                ? Icons.trending_up_rounded
                : tendenciaPct < 0
                ? Icons.trending_down_rounded
                : Icons.trending_flat_rounded,
            size: 16,
            color: texto,
          ),
          const SizedBox(width: 5),
          Text(
            '$signo${tendenciaPct.toStringAsFixed(1)} % vs ant.',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: texto,
            ),
          ),
        ],
      ),
    );
  }
}

class _TablaDetalleKpi extends StatelessWidget {
  const _TablaDetalleKpi({required this.tabla});

  final TablaKpi tabla;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStatePropertyAll<Color>(
          scheme.surfaceContainerHigh,
        ),
        columnSpacing: 16,
        horizontalMargin: 12,
        columns: <DataColumn>[
          for (final String col in tabla.columnas)
            DataColumn(
              label: Text(
                col,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
        rows: <DataRow>[
          for (final List<String> fila in tabla.filas)
            DataRow(
              cells: <DataCell>[
                for (final String celda in fila)
                  DataCell(Text(celda, style: const TextStyle(fontSize: 14))),
              ],
            ),
        ],
      ),
    );
  }
}
