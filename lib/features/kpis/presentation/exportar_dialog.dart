import 'package:flutter/material.dart';

import '../../../core/zoom/eco_overlays.dart';
import '../data/kpis_repository.dart';
import '../domain/kpi_dashboard.dart';

/// Diálogo de exportación: qué datos, en qué formato y, si se piden KPI,
/// cuáles. El período es el elegido en Analítica ([periodo]).
Future<SeleccionExportacion?> showExportarDialog(
  BuildContext context, {
  required String periodo,
  required List<IndicadorKpi> kpis,
}) => showEcoDialog<SeleccionExportacion>(
  context: context,
  builder: (BuildContext ctx) => _ExportarDialog(periodo: periodo, kpis: kpis),
);

class _ExportarDialog extends StatefulWidget {
  const _ExportarDialog({required this.periodo, required this.kpis});

  final String periodo;
  final List<IndicadorKpi> kpis;

  @override
  State<_ExportarDialog> createState() => _ExportarDialogState();
}

class _ExportarDialogState extends State<_ExportarDialog> {
  final Set<String> _conjuntos = <String>{'kpis'};
  late final Set<String> _kpis = <String>{
    for (final IndicadorKpi k in widget.kpis) k.id,
  };
  FormatoReporte _formato = FormatoReporte.pdf;

  bool get _conKpi => _conjuntos.contains('kpis');

  bool get _listo => _conjuntos.isNotEmpty && (!_conKpi || _kpis.isNotEmpty);

  Widget _casilla(String texto, Set<String> seleccion, String clave) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(texto),
        value: seleccion.contains(clave),
        onChanged: (bool? v) => setState(() {
          v == true ? seleccion.add(clave) : seleccion.remove(clave);
        }),
      );

  @override
  Widget build(BuildContext context) {
    const titulo = TextStyle(fontWeight: FontWeight.w800, fontSize: 16);
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Exportar'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Período: ${widget.periodo}'),
              const SizedBox(height: 12),
              const Text('Formato', style: titulo),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final FormatoReporte f in FormatoReporte.values)
                    ChoiceChip(
                      label: Text(f.etiqueta),
                      selected: _formato == f,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => setState(() => _formato = f),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Qué exportar', style: titulo),
              for (final MapEntry<String, String> c
                  in conjuntosExportables.entries)
                _casilla(c.value, _conjuntos, c.key),
              if (_conKpi && widget.kpis.isNotEmpty) ...<Widget>[
                const Divider(),
                const Text('KPI a incluir', style: titulo),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => setState(
                        () => _kpis.addAll(<String>[
                          for (final IndicadorKpi k in widget.kpis) k.id,
                        ]),
                      ),
                      child: const Text('Todos'),
                    ),
                    TextButton(
                      onPressed: () => setState(_kpis.clear),
                      child: const Text('Ninguno'),
                    ),
                  ],
                ),
                for (final IndicadorKpi k in widget.kpis)
                  _casilla('${k.id} · ${k.titulo}', _kpis, k.id),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: !_listo
              ? null
              : () => Navigator.of(context).pop(
                  SeleccionExportacion(
                    formato: _formato,
                    conjuntos: <String>[
                      for (final String c in conjuntosExportables.keys)
                        if (_conjuntos.contains(c)) c,
                    ],
                    // Vacío significa todos.
                    kpis: !_conKpi || _kpis.length == widget.kpis.length
                        ? const <String>[]
                        : (_kpis.toList()..sort()),
                  ),
                ),
          child: const Text('Descargar'),
        ),
      ],
    );
  }
}
