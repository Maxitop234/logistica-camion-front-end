import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../application/camiones_notifier.dart';
import '../domain/camion.dart';

/// Abre el formulario para crear un camión o editar [camion].
Future<void> showCamionFormDialog(BuildContext context, {Camion? camion}) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _CamionFormDialog(camion: camion),
    );

/// Diálogo con el formulario del camión organizado por secciones: datos del
/// vehículo y asignación de chofer (sin mezclar disponibilidad ni baja).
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
  late final TextEditingController _rendimiento;
  late final TextEditingController _arriendoDiario;
  int? _choferId;
  bool _arrendado = true;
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
    _rendimiento = TextEditingController(
      text: c?.rendimientoKmL?.toString() ?? '',
    );
    _arriendoDiario = TextEditingController(
      text: c?.costoArriendoDiario?.toString() ?? '',
    );
    _choferId = c?.choferId;
    _arrendado = c?.arrendado ?? true;
  }

  @override
  void dispose() {
    _patente.dispose();
    _marca.dispose();
    _modelo.dispose();
    _anio.dispose();
    _capacidad.dispose();
    _rendimiento.dispose();
    _arriendoDiario.dispose();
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
    final rendTexto = _rendimiento.text.trim().replaceAll(',', '.');
    final arrTexto = _arriendoDiario.text.trim();
    final datos = <String, Object?>{
      'patente': _patente.text.trim(),
      'marca': _marca.text.trim(),
      'modelo': _modelo.text.trim(),
      'anio': int.parse(_anio.text.trim()),
      'capacidad_kg': double.parse(_capacidad.text.trim().replaceAll(',', '.')),
      'rendimiento_km_l': rendTexto.isEmpty ? null : double.parse(rendTexto),
      'arrendado': _arrendado,
      'costo_arriendo_diario': !_arrendado || arrTexto.isEmpty
          ? null
          : int.parse(arrTexto),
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
    final scheme = Theme.of(context).colorScheme;
    // Solo choferes sin camión (o el que ya maneja este camión): el backend
    // rechaza asignar un chofer que ya tiene otro camión.
    final choferes = (ref.watch(choferesProvider).value ?? const [])
        .where((c) => c.asignableA(widget.camion?.id) || c.id == _choferId)
        .toList();

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(_esEdicion ? 'Editar camión' : 'Nuevo camión'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: <Widget>[
                const SizedBox(height: 2),
                _EncabezadoSeccion(
                  icono: Icons.local_shipping_outlined,
                  titulo: 'Datos del vehículo',
                  color: scheme.primary,
                ),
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
                Divider(height: 12, color: scheme.outlineVariant),
                _EncabezadoSeccion(
                  icono: Icons.local_gas_station_outlined,
                  titulo: 'Datos económicos (KPI)',
                  color: scheme.primary,
                ),
                TextFormField(
                  controller: _rendimiento,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Rendimiento (km/L)',
                    hintText: 'Ej. 4.5',
                  ),
                  validator: (String? v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) {
                      return null;
                    }
                    final n = double.tryParse(t.replaceAll(',', '.'));
                    return (n == null || n <= 0 || n > 50)
                        ? 'Ingresa un rendimiento entre 0,1 y 50 km/L'
                        : null;
                  },
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Arrendado'),
                  subtitle: Text(
                    _arrendado
                        ? 'Sí: tiene costo de arriendo diario'
                        : 'No: camión propio, sin costo de arriendo',
                  ),
                  value: _arrendado,
                  onChanged: (bool? v) =>
                      setState(() => _arrendado = v ?? true),
                ),
                if (_arrendado)
                  TextFormField(
                    controller: _arriendoDiario,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: r'Arriendo diario ($/día)',
                      hintText: 'Ej. 95000',
                    ),
                    validator: (String? v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) {
                        return null;
                      }
                      final n = int.tryParse(t);
                      return (n == null || n < 0)
                          ? 'Ingresa un monto entero mayor o igual a 0'
                          : null;
                    },
                  ),
                if (_esEdicion) ...<Widget>[
                  Divider(height: 12, color: scheme.outlineVariant),
                  _EncabezadoSeccion(
                    icono: Icons.person_outline_rounded,
                    titulo: 'Asignación',
                    color: scheme.primary,
                  ),
                  EcoSelectField<int?>(
                    label: 'Chofer asignado',
                    value: choferes.any((c) => c.id == _choferId)
                        ? _choferId
                        : null,
                    options: <int?, String>{
                      null: 'Sin asignar',
                      for (final c in choferes) c.id: c.nombre,
                    },
                    onChanged: (int? v) => setState(() => _choferId = v),
                  ),
                  Text(
                    'Solo se listan choferes sin camión asignado.',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 14, color: scheme.error),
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

class _EncabezadoSeccion extends StatelessWidget {
  const _EncabezadoSeccion({
    required this.icono,
    required this.titulo,
    required this.color,
  });

  final IconData icono;
  final String titulo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          titulo,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}
