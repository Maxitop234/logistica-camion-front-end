import 'package:flutter/material.dart';

import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_charts.dart';
import '../domain/kpi_dashboard.dart';

/// Colores (fondo / texto) e ícono consistentes de cada estado del semáforo,
/// compartidos entre la franja de resumen superior y las tarjetas KPI.
({Color fondo, Color texto, IconData icono}) semaforoVisual(
  BuildContext context,
  SemaforoKpi semaforo,
) {
  final scheme = Theme.of(context).colorScheme;
  final eco = context.eco;
  return switch (semaforo) {
    SemaforoKpi.cumple => (
      fondo: eco.exitoContenedor,
      texto: eco.onExitoContenedor,
      icono: Icons.check_circle_outline_rounded,
    ),
    SemaforoKpi.cerca => (
      fondo: eco.pendienteContenedor,
      texto: eco.onPendienteContenedor,
      icono: Icons.warning_amber_rounded,
    ),
    SemaforoKpi.noCumple => (
      fondo: scheme.errorContainer,
      texto: scheme.onErrorContainer,
      icono: Icons.cancel_outlined,
    ),
    SemaforoKpi.sinDatos => (
      fondo: scheme.surfaceContainerHighest,
      texto: scheme.onSurfaceVariant,
      icono: Icons.remove_circle_outline_rounded,
    ),
  };
}

/// Distintivo de semáforo (color de alto contraste + ícono + texto).
class SemaforoKpiBadge extends StatelessWidget {
  const SemaforoKpiBadge({super.key, required this.semaforo, this.etiqueta});

  final SemaforoKpi semaforo;
  final String? etiqueta;

  @override
  Widget build(BuildContext context) {
    final v = semaforoVisual(context, semaforo);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: v.fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(v.icono, size: 16, color: v.texto),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              etiqueta ?? semaforo.etiqueta,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: v.texto,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta compacta y desplegable para cada uno de los 11 KPI de negocio.
class KpiBusinessCard extends StatefulWidget {
  const KpiBusinessCard({
    super.key,
    required this.kpi,
    required this.expandido,
    required this.onToggle,
  });

  final IndicadorKpi kpi;
  final bool expandido;
  final VoidCallback onToggle;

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
    final expandido = widget.expandido;
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final vistas = k.vistasConContenido;
    final vistaActual = _vistaActiva;

    Widget botonToggle({Key? key}) => expandido
        ? FilledButton.tonal(
            key: key,
            onPressed: widget.onToggle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('Ocultar detalle'),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.expand_more_rounded),
                ),
              ],
            ),
          )
        : OutlinedButton(
            key: key,
            onPressed: widget.onToggle,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text('Ver detalle'),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.expand_more_rounded),
                ),
              ],
            ),
          );

    final badgesCabecera = Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        SemaforoKpiBadge(semaforo: k.semaforo),
      ],
    );

    final resumenCompacto = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Cabecera compacta: código, proyección (si aplica), semáforo y botón
        // «Ocultar detalle» arriba cuando la tarjeta está desplegada.
        if (expandido)
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                badgesCabecera,
                botonToggle(
                  key: ValueKey<String>('kpi-ocultar-arriba-${k.id}'),
                ),
              ],
            ),
          )
        else
          badgesCabecera,
        const SizedBox(height: 10),
        Text(
          k.titulo,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          k.sinDatosSuficientes ? 'Sin datos' : (k.valorFormateado ?? '—'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: k.sinDatosSuficientes
                ? scheme.onSurfaceVariant
                : scheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.flag_outlined,
                size: 16,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Meta: ${k.meta}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final botonDetalle = Align(
      alignment: Alignment.centerLeft,
      child: botonToggle(key: ValueKey<String>('kpi-toggle-abajo-${k.id}')),
    );

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          resumenCompacto,
          if (expandido) ...<Widget>[
            const SizedBox(height: 14),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 14),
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
                      child: Text(
                        k.mensajeSinDatos,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              if (k.tendenciaPct != null) ...<Widget>[
                _TendenciaChip(
                  tendenciaPct: k.tendenciaPct!,
                  positiva: k.tendenciaPositiva,
                ),
                const SizedBox(height: 10),
              ],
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
                              if (m.serie.isNotEmpty &&
                                  !_repiteDesglosePrincipal(
                                    m.serie,
                                    k,
                                  )) ...<Widget>[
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
          const SizedBox(height: 12),
          botonDetalle,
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
    if (unidad == r'$' || unidad == r'$/punto') {
      return '\$$numero';
    }
    return unidad.isEmpty ? numero : '$numero $unidad';
  }

  /// Devuelve true cuando [serie] repite exactamente el mismo desglose
  /// (`etiqueta` y `valor`) ya mostrado en la vista principal del KPI.
  bool _repiteDesglosePrincipal(List<ItemKpi> serie, IndicadorKpi k) {
    if (serie.isEmpty) {
      return false;
    }
    bool igualA(List<ItemKpi> referencia) {
      if (serie.length != referencia.length) {
        return false;
      }
      for (var i = 0; i < serie.length; i++) {
        if (serie[i].etiqueta != referencia[i].etiqueta ||
            (serie[i].valor - referencia[i].valor).abs() > 0.001) {
          return false;
        }
      }
      return true;
    }

    return igualA(k.comparacionBarras) || igualA(k.seriesLinea);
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
