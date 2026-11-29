import 'package:flutter/material.dart';

import '../../../core/format/zona_horaria.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../domain/arriendo.dart';

/// Monto y periodo del arriendo, con su equivalente diario debajo.
class CamposArriendo extends StatelessWidget {
  const CamposArriendo({
    super.key,
    required this.monto,
    required this.periodo,
    required this.onPeriodo,
  });

  final TextEditingController monto;
  final PeriodoArriendo periodo;
  final ValueChanged<PeriodoArriendo> onPeriodo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: <Widget>[
        TextFormField(
          controller: monto,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: r'Monto del arriendo ($)',
            hintText: 'Ej. 95000',
          ),
          validator: (String? v) {
            final t = (v ?? '').trim();
            final n = int.tryParse(t);
            return t.isNotEmpty && (n == null || n < 0)
                ? 'Ingresa un monto entero mayor o igual a 0'
                : null;
          },
        ),
        EcoSelectField<PeriodoArriendo>(
          label: 'Periodo',
          value: periodo,
          options: <PeriodoArriendo, String>{
            for (final p in PeriodoArriendo.values) p: p.etiqueta,
          },
          onChanged: onPeriodo,
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: monto,
          builder: (BuildContext context, TextEditingValue v, _) {
            final n = int.tryParse(v.text.trim());
            if (n == null || n < 0) {
              return const SizedBox.shrink();
            }
            return Text(
              '≈ ${pesos(periodo.costoDiario(n, hoyNegocio()))} por día',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            );
          },
        ),
      ],
    );
  }
}
