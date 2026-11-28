import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../application/camiones_notifier.dart';
import '../domain/camion.dart';

/// «Capacidad y arriendo»: aplica los mismos valores a varios camiones.
Future<void> showCamionesMasivoDialog(
  BuildContext context, {
  required List<Camion> camiones,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) => _MasivoDialog(camiones: camiones),
);

class _MasivoDialog extends ConsumerStatefulWidget {
  const _MasivoDialog({required this.camiones});

  final List<Camion> camiones;

  @override
  ConsumerState<_MasivoDialog> createState() => _MasivoDialogState();
}

class _MasivoDialogState extends ConsumerState<_MasivoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _capacidad = TextEditingController();
  final _arriendo = TextEditingController();
  late final Set<int> _elegidos = <int>{
    for (final Camion c in widget.camiones) c.id,
  };

  /// `null` = no cambiar.
  bool? _arrendado;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _capacidad.dispose();
    _arriendo.dispose();
    super.dispose();
  }

  Future<void> _aplicar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final capacidad = _capacidad.text.trim().replaceAll(',', '.');
    final arriendo = _arriendo.text.trim();
    final datos = <String, Object?>{
      if (capacidad.isNotEmpty) 'capacidad_kg': double.parse(capacidad),
      if (arriendo.isNotEmpty && _arrendado != false)
        'costo_arriendo_diario': int.parse(arriendo),
      'arrendado': ?_arrendado,
    };
    if (datos.isEmpty) {
      setState(() => _error = 'Completa al menos un dato para aplicar.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(camionesProvider.notifier)
          .actualizarEnMasa(_elegidos.toList(), datos);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Capacidad y arriendo'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: <Widget>[
                const Text(
                  'Los datos que dejes vacíos no se modifican. El cambio de '
                  'arriendo rige desde hoy y no altera períodos anteriores.',
                ),
                TextFormField(
                  controller: _capacidad,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Capacidad (kg)',
                  ),
                  validator: (String? v) {
                    final t = (v ?? '').trim().replaceAll(',', '.');
                    final n = double.tryParse(t);
                    return t.isNotEmpty && (n == null || n <= 0)
                        ? 'Ingresa una capacidad mayor a 0'
                        : null;
                  },
                ),
                EcoSelectField<bool?>(
                  label: 'Arrendado',
                  value: _arrendado,
                  options: const <bool?, String>{
                    null: 'No cambiar',
                    true: 'Sí',
                    false: 'No (camión propio)',
                  },
                  onChanged: (bool? v) => setState(() => _arrendado = v),
                ),
                if (_arrendado != false)
                  TextFormField(
                    controller: _arriendo,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: r'Arriendo diario ($/día)',
                    ),
                    validator: (String? v) {
                      final t = (v ?? '').trim();
                      final n = int.tryParse(t);
                      return t.isNotEmpty && (n == null || n < 0)
                          ? 'Ingresa un monto entero mayor o igual a 0'
                          : null;
                    },
                  ),
                Text(
                  'Camiones (${_elegidos.length} de ${widget.camiones.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                for (final Camion c in widget.camiones)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text('${c.patente} · ${c.marca} ${c.modelo}'),
                    value: _elegidos.contains(c.id),
                    onChanged: (bool? v) => setState(() {
                      v == true ? _elegidos.add(c.id) : _elegidos.remove(c.id);
                    }),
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
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _saving || _elegidos.isEmpty ? null : _aplicar,
          child: const Text('Aplicar'),
        ),
      ],
    );
  }
}
