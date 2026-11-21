import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/kpis_notifier.dart';
import '../domain/kpi_dashboard.dart';

/// Abre el diálogo de parámetros generales usados en el cálculo de los KPI.
Future<void> showParametrosKpiDialog(
  BuildContext context, {
  required List<ParametroOperativoKpi> parametros,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) => _ParametrosKpiDialog(parametros: parametros),
);

class _ParametrosKpiDialog extends ConsumerStatefulWidget {
  const _ParametrosKpiDialog({required this.parametros});

  final List<ParametroOperativoKpi> parametros;

  @override
  ConsumerState<_ParametrosKpiDialog> createState() =>
      _ParametrosKpiDialogState();
}

class _ParametrosKpiDialogState extends ConsumerState<_ParametrosKpiDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controllers = <String, TextEditingController>{
      for (final ParametroOperativoKpi p in widget.parametros)
        p.clave: TextEditingController(
          text: p.valor == p.valor.roundToDouble()
              ? p.valor.toStringAsFixed(0)
              : p.valor.toString(),
        ),
    };
  }

  @override
  void dispose() {
    for (final TextEditingController c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final payload = <String, double>{
      for (final ParametroOperativoKpi p in widget.parametros)
        p.clave: double.parse(
          _controllers[p.clave]!.text.trim().replaceAll(',', '.'),
        ),
    };
    try {
      await ref.read(kpiDashboardProvider.notifier).guardarParametros(payload);
      if (mounted) {
        Navigator.of(context).pop();
        showEcoSnackBar(
          messenger,
          'Parámetros operativos actualizados. KPI recalculados.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;

    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Parámetros generales de KPI'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: <Widget>[
                Text(
                  'Ajusta los valores reales de Terranova. Los campos marcados '
                  'como «Valor de referencia» aún no han sido personalizados.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                for (final ParametroOperativoKpi p in widget.parametros)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            p.etiqueta,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: p.esReferencia
                                  ? eco.pendienteContenedor
                                  : eco.exitoContenedor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              p.esReferencia
                                  ? 'Valor de referencia'
                                  : 'Personalizado',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.esReferencia
                                    ? eco.onPendienteContenedor
                                    : eco.onExitoContenedor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.descripcion,
                        style: TextStyle(
                          fontSize: 14,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _controllers[p.clave],
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: '${p.etiqueta} (${p.unidad})',
                          suffixText: p.unidad,
                        ),
                        validator: (String? v) {
                          final n = double.tryParse(
                            (v ?? '').trim().replaceAll(',', '.'),
                          );
                          if (n == null || n < p.min || n > p.max) {
                            return 'Debe estar entre ${p.min.toStringAsFixed(0)} y ${p.max.toStringAsFixed(0)}';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 14, color: scheme.error),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: Text(_guardando ? 'Guardando...' : 'Guardar parámetros'),
        ),
      ],
    );
  }
}
