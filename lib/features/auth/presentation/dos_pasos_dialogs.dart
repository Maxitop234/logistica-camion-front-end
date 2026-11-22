import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/campo_password.dart';
import '../../../core/widgets/qr_view.dart';
import '../../../core/widgets/secreto_una_vez_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../application/auth_notifier.dart';
import '../data/cuenta_repository.dart';

/// Flujo para activar la verificación en dos pasos: QR, primer código y
/// códigos de recuperación (única vez).
Future<void> mostrarActivarDosPasos(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _ActivarDosPasosDialog(),
    );

/// Pide la contraseña actual para desactivar el 2FA propio.
Future<void> mostrarDesactivarDosPasos(BuildContext context) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => const _DesactivarDosPasosDialog(),
    );

class _ActivarDosPasosDialog extends ConsumerStatefulWidget {
  const _ActivarDosPasosDialog();

  @override
  ConsumerState<_ActivarDosPasosDialog> createState() =>
      _ActivarDosPasosDialogState();
}

class _ActivarDosPasosDialogState
    extends ConsumerState<_ActivarDosPasosDialog> {
  final _codigo = TextEditingController();
  ActivacionDosPasos? _activacion;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_iniciar);
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _iniciar() async {
    try {
      final a = await ref.read(cuentaRepositoryProvider).iniciarDosPasos();
      if (mounted) {
        setState(() {
          _activacion = a;
          _cargando = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _cargando = false;
        });
      }
    }
  }

  Future<void> _confirmar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final codigos = await ref
          .read(cuentaRepositoryProvider)
          .confirmarDosPasos(_codigo.text.trim());
      await ref.read(authProvider.notifier).actualizarDosPasos(activo: true);
      if (!mounted) {
        return;
      }
      final navegador = Navigator.of(context);
      final contexto = context;
      navegador.pop();
      if (contexto.mounted) {
        await mostrarSecretoUnaVez(
          contexto,
          titulo: 'Códigos de recuperación',
          explicacion: 'Guarda estos 8 códigos en un lugar seguro. Cada uno sirve una sola vez si pierdes tu app autenticadora.',
          secreto: codigos.join('\n'),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _cargando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final a = _activacion;
    return AlertDialog(
      title: const Text('Verificación en dos pasos'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: <Widget>[
              if (a != null) ...<Widget>[
                const Text(
                  '1. Escanea el QR con una app autenticadora (Google Authenticator, Microsoft Authenticator, Aegis…).',
                ),
                Center(child: QrView(datos: a.urlOtpauth)),
                const Text('¿No puedes escanear? Ingresa esta clave a mano:'),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: SelectableText(
                        a.secreto,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar clave',
                      icon: const Icon(Icons.copy),
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: a.secreto)),
                    ),
                  ],
                ),
                const Text(
                  '2. Escribe el código de 6 dígitos que muestra la app.',
                ),
                TextField(
                  controller: _codigo,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Código'),
                  onSubmitted: (_) => _confirmar(),
                ),
              ],
              if (_cargando) const Center(child: CircularProgressIndicator()),
              if (_error != null)
                Text(_error!, style: TextStyle(color: scheme.error)),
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
          onPressed: (_cargando || a == null) ? null : _confirmar,
          child: const Text('Activar'),
        ),
      ],
    );
  }
}

class _DesactivarDosPasosDialog extends ConsumerStatefulWidget {
  const _DesactivarDosPasosDialog();

  @override
  ConsumerState<_DesactivarDosPasosDialog> createState() =>
      _DesactivarDosPasosDialogState();
}

class _DesactivarDosPasosDialogState
    extends ConsumerState<_DesactivarDosPasosDialog> {
  final _password = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _desactivar() async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(cuentaRepositoryProvider)
          .desactivarDosPasos(_password.text);
      await ref.read(authProvider.notifier).actualizarDosPasos(activo: false);
      if (mounted) {
        Navigator.of(context).pop();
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
    return AlertDialog(
      title: const Text('Desactivar verificación en dos pasos'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: <Widget>[
            const Text('Confirma con tu contraseña actual.'),
            CampoPassword(controller: _password, label: 'Contraseña actual'),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _desactivar,
          child: const Text('Desactivar'),
        ),
      ],
    );
  }
}
