import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../driver/application/sync_outbox_service.dart';
import '../domain/carga_combustible.dart';

/// Clave del último precio por litro ingresado en este teléfono.
const String ultimoPrecioLitroKey = 'combustible_ultimo_precio';

/// Formulario «Registrar carga de combustible». La carga entra a la misma cola
/// offline que las recolecciones.
Future<void> showRegistrarCargaDialog(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final zoom = EcoZoomScope.of(context);
  final guardada = await showEcoDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => const _RegistrarCargaDialog(),
  );
  if (guardada == true) {
    showEcoSnackBar(
      messenger,
      'Carga guardada. Se enviará apenas haya señal.',
      zoom: zoom,
    );
  }
}

class _RegistrarCargaDialog extends ConsumerStatefulWidget {
  const _RegistrarCargaDialog();

  @override
  ConsumerState<_RegistrarCargaDialog> createState() =>
      _RegistrarCargaDialogState();
}

class _RegistrarCargaDialogState extends ConsumerState<_RegistrarCargaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _precio = TextEditingController(
    text: ref.read(sharedPreferencesProvider).getString(ultimoPrecioLitroKey),
  );
  final _monto = TextEditingController();
  String _tipo = 'diesel';
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _precio.dispose();
    _monto.dispose();
    super.dispose();
  }

  double? get _precioLitro =>
      double.tryParse(_precio.text.trim().replaceAll(',', '.'));

  /// El monto en pesos se escribe con o sin puntos de miles.
  int? get _montoPesos => int.tryParse(_monto.text.replaceAll('.', '').trim());

  Future<void> _confirmar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(syncOutboxProvider.notifier)
          .encolarCombustible(
            tipo: _tipo,
            precioLitro: _precioLitro!,
            monto: _montoPesos!,
            cargadaEn: DateTime.now(),
          );
      unawaited(
        ref
            .read(sharedPreferencesProvider)
            .setString(ultimoPrecioLitroKey, _precio.text.trim()),
      );
      if (mounted) {
        Navigator.of(context).pop(true);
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
    final litros = litrosCargados(_montoPesos, _precioLitro);
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Registrar carga de combustible'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: <Widget>[
                const SizedBox(height: 2),
                EcoSelectField<String>(
                  label: 'Tipo de combustible',
                  value: _tipo,
                  options: tiposCombustible,
                  onChanged: (String v) => setState(() => _tipo = v),
                ),
                TextFormField(
                  controller: _precio,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: r'Precio por litro ($)',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (_) {
                    final p = _precioLitro;
                    return p == null || p < 100 || p > 10000
                        ? 'Ingresa un precio entre 100 y 10.000'
                        : null;
                  },
                ),
                TextFormField(
                  controller: _monto,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monto pagado (CLP)',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (_) {
                    final m = _montoPesos;
                    return m == null || m < 500 || m > 5000000
                        ? 'Ingresa un monto desde 500'
                        : null;
                  },
                ),
                Text(
                  litros == null
                      ? 'Los litros se calculan al ingresar precio y monto.'
                      : 'Litros: ${litros.toStringAsFixed(2).replaceAll('.', ',')}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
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
          onPressed: _guardando ? null : _confirmar,
          child: const Text('Confirmar carga'),
        ),
      ],
    );
  }
}
