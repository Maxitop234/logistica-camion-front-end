import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../application/camiones_notifier.dart';
import '../domain/camion.dart';

/// Abre el formulario para crear un camión o editar [camion].
Future<void> showCamionFormDialog(BuildContext context, {Camion? camion}) =>
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _CamionFormDialog(camion: camion),
    );

/// Diálogo con el formulario del camión: valida, guarda y muestra errores del API.
class _CamionFormDialog extends ConsumerStatefulWidget {
  const _CamionFormDialog({this.camion});

  final Camion? camion;

  @override
  ConsumerState<_CamionFormDialog> createState() => _CamionFormDialogState();
}

class _CamionFormDialogState extends ConsumerState<_CamionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _patente;
  late final TextEditingController _marca;
  late final TextEditingController _modelo;
  late final TextEditingController _anio;
  late final TextEditingController _capacidad;
  late String _estado;
  int? _choferId;
  bool _saving = false;
  String? _error;

  bool get _esEdicion => widget.camion != null;

  @override
  void initState() {
    super.initState();
    final c = widget.camion;
    _patente = TextEditingController(text: c?.patente);
    _marca = TextEditingController(text: c?.marca);
    _modelo = TextEditingController(text: c?.modelo);
    _anio = TextEditingController(text: c?.anio.toString());
    _capacidad = TextEditingController(text: c?.capacidadKg.toString());
    _estado = c?.estadoOperativo ?? 'disponible';
    _choferId = c?.choferId;
  }

  @override
  void dispose() {
    _patente.dispose();
    _marca.dispose();
    _modelo.dispose();
    _anio.dispose();
    _capacidad.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final datos = <String, Object?>{
      'patente': _patente.text.trim(),
      'marca': _marca.text.trim(),
      'modelo': _modelo.text.trim(),
      'anio': int.parse(_anio.text.trim()),
      'capacidad_kg': double.parse(_capacidad.text.trim().replaceAll(',', '.')),
      if (_esEdicion) 'estado_operativo': _estado,
      if (_esEdicion) 'chofer_actual_id': _choferId,
    };
    try {
      await ref
          .read(camionesProvider.notifier)
          .guardar(widget.camion?.id, datos);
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

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final choferes = ref.watch(choferesProvider).value ?? const [];

    return AlertDialog(
      title: Text(_esEdicion ? 'Editar camión' : 'Nuevo camión'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              // Separación entre campos (los campos del tema van rellenos).
              spacing: 12,
              children: <Widget>[
                TextFormField(
                  controller: _patente,
                  decoration: const InputDecoration(labelText: 'Patente'),
                  validator: _requerido,
                ),
                TextFormField(
                  controller: _marca,
                  decoration: const InputDecoration(labelText: 'Marca'),
                  validator: _requerido,
                ),
                TextFormField(
                  controller: _modelo,
                  decoration: const InputDecoration(labelText: 'Modelo'),
                  validator: _requerido,
                ),
                TextFormField(
                  controller: _anio,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Año'),
                  validator: (String? v) =>
                      int.tryParse(v?.trim() ?? '') == null
                      ? 'Ingresa un año válido'
                      : null,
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
                    final n = double.tryParse(
                      (v ?? '').trim().replaceAll(',', '.'),
                    );
                    return (n == null || n <= 0)
                        ? 'Ingresa una capacidad mayor a 0'
                        : null;
                  },
                ),
                if (_esEdicion) ...<Widget>[
                  DropdownButtonFormField<String>(
                    initialValue: _estado,
                    decoration: const InputDecoration(
                      labelText: 'Estado operativo',
                    ),
                    items: <DropdownMenuItem<String>>[
                      for (final MapEntry<String, String> e
                          in estadosOperativos.entries)
                        DropdownMenuItem<String>(
                          value: e.key,
                          child: Text(e.value),
                        ),
                    ],
                    onChanged: (String? v) =>
                        setState(() => _estado = v ?? _estado),
                  ),
                  DropdownButtonFormField<int?>(
                    initialValue: choferes.any((c) => c.id == _choferId)
                        ? _choferId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Chofer asignado',
                    ),
                    items: <DropdownMenuItem<int?>>[
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Sin asignar'),
                      ),
                      for (final c in choferes)
                        DropdownMenuItem<int?>(
                          value: c.id,
                          child: Text(c.nombre),
                        ),
                    ],
                    onChanged: (int? v) => setState(() => _choferId = v),
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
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
          onPressed: _saving ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
