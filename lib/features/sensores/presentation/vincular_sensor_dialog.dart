import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../application/dispositivos_notifiers.dart';
import '../domain/dispositivo.dart';

/// Abre el diálogo para aprobar un sensor nuevo con el código de su etiqueta.
/// [codigoHardware] precarga el sensor elegido desde la lista de pendientes.
Future<void> showVincularSensorDialog(
  BuildContext context, {
  String? codigoHardware,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) =>
      _VincularSensorDialog(codigoHardware: codigoHardware),
);

class _VincularSensorDialog extends ConsumerStatefulWidget {
  const _VincularSensorDialog({this.codigoHardware});

  final String? codigoHardware;

  @override
  ConsumerState<_VincularSensorDialog> createState() =>
      _VincularSensorDialogState();
}

class _VincularSensorDialogState extends ConsumerState<_VincularSensorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _qr;
  late final TextEditingController _hardware;
  final _codigo = TextEditingController();
  final _nombre = TextEditingController();
  final _direccion = TextEditingController();
  final _latitud = TextEditingController();
  final _longitud = TextEditingController();
  bool _crearPunto = false;
  String _tipoPunto = 'calle';
  int? _puntoId;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _qr = TextEditingController();
    _hardware = TextEditingController(text: widget.codigoHardware);
  }

  @override
  void dispose() {
    for (final c in <TextEditingController>[
      _qr,
      _hardware,
      _codigo,
      _nombre,
      _direccion,
      _latitud,
      _longitud,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Un lector de QR escribe `ECO-0001|K7QM-2XPD-9F4T`: se reparte en los dos campos.
  void _alEscanear(String texto) {
    final etiqueta = CodigoEtiqueta.desdeQr(texto);
    if (etiqueta != null) {
      _hardware.text = etiqueta.codigoHardware;
      _codigo.text = etiqueta.codigo;
      setState(() => _error = null);
    }
  }

  String? _obligatorio(String? v, String campo) =>
      (v == null || v.trim().isEmpty) ? 'Ingresa $campo.' : null;

  String? _numero(String? v, String campo) =>
      double.tryParse((v ?? '').trim().replaceAll(',', '.')) == null
      ? 'Ingresa $campo (número).'
      : null;

  Future<void> _aprobar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_crearPunto && _puntoId == null) {
      setState(() => _error = 'Elige el punto donde se instalará el sensor.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final d = await ref
          .read(dispositivosProvider.notifier)
          .aprobar(
            codigoHardware: _hardware.text.trim(),
            codigoVinculacion: _codigo.text.trim(),
            puntoId: _crearPunto ? null : _puntoId,
            punto: _crearPunto
                ? <String, Object?>{
                    'nombre': _nombre.text.trim(),
                    'direccion': _direccion.text.trim(),
                    'tipo_punto': _tipoPunto,
                    'latitud': double.parse(
                      _latitud.text.trim().replaceAll(',', '.'),
                    ),
                    'longitud': double.parse(
                      _longitud.text.trim().replaceAll(',', '.'),
                    ),
                  }
                : null,
          );
      ref.invalidate(puntosAdminProvider);
      navigator.pop();
      showEcoSnackBar(
        messenger,
        'Sensor ${d.codigoHardware} vinculado a ${d.punto?.nombre ?? 'un punto'}. '
        'Retirará su token solo.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _enviando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final puntos = ref.watch(puntosAdminProvider);
    final libres = (puntos.value ?? const <PuntoReciclaje>[])
        .where((PuntoReciclaje p) => p.activo && !p.tieneSensor)
        .toList();

    return AlertDialog(
      title: const Text('Vincular sensor'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'El sensor debe haberse anunciado (encendido y con red). '
                  'Escanea el QR de su etiqueta con un lector, o escribe los '
                  'dos códigos.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _qr,
                  onChanged: _alEscanear,
                  decoration: const InputDecoration(
                    labelText: 'Escanear o pegar el QR',
                    hintText: 'ECO-0001|XXXX-XXXX-XXXX',
                    prefixIcon: Icon(Icons.qr_code_2_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hardware,
                  decoration: const InputDecoration(
                    labelText: 'Código del sensor',
                    hintText: 'ECO-0001',
                  ),
                  validator: (String? v) =>
                      _obligatorio(v, 'el código del sensor'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _codigo,
                  decoration: const InputDecoration(
                    labelText: 'Código de vinculación',
                    hintText: 'XXXX-XXXX-XXXX',
                  ),
                  validator: (String? v) =>
                      _obligatorio(v, 'el código de vinculación'),
                ),
                const SizedBox(height: 16),
                SegmentedButton<bool>(
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Punto existente'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Crear punto'),
                    ),
                  ],
                  selected: <bool>{_crearPunto},
                  onSelectionChanged: (Set<bool> s) =>
                      setState(() => _crearPunto = s.first),
                ),
                const SizedBox(height: 12),
                if (!_crearPunto)
                  EcoSelectField<int?>(
                    label: 'Punto',
                    value: _puntoId,
                    options: <int?, String>{
                      null: libres.isEmpty
                          ? 'No hay puntos sin sensor'
                          : 'Elige un punto',
                      for (final PuntoReciclaje p in libres) p.id: p.nombre,
                    },
                    onChanged: (int? v) => setState(() => _puntoId = v),
                  )
                else ...<Widget>[
                  TextFormField(
                    controller: _nombre,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del punto',
                    ),
                    validator: (String? v) => _obligatorio(v, 'el nombre'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _direccion,
                    decoration: const InputDecoration(labelText: 'Dirección'),
                    validator: (String? v) => _obligatorio(v, 'la dirección'),
                  ),
                  const SizedBox(height: 12),
                  EcoSelectField<String>(
                    label: 'Tipo de punto',
                    value: _tipoPunto,
                    options: const <String, String>{
                      'calle': 'Calle',
                      'condominio': 'Condominio',
                    },
                    onChanged: (String v) => setState(() => _tipoPunto = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _latitud,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Latitud',
                          ),
                          validator: (String? v) => _numero(v, 'la latitud'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _longitud,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Longitud',
                          ),
                          validator: (String? v) => _numero(v, 'la longitud'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'El sector se asigna al más cercano y el punto queda para revisión.',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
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
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actions: <Widget>[
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _aprobar,
          child: const Text('Aprobar y vincular'),
        ),
      ],
    );
  }
}
