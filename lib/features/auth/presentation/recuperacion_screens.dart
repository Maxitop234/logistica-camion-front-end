import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/generador_password.dart';
import '../../../core/widgets/campo_password.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../application/auth_notifier.dart';
import '../domain/auth_session.dart';

/// Opciones públicas del servidor; si fallan, no se ofrece nada opcional.
final opcionesAuthProvider = FutureProvider<OpcionesAuth>(
  (Ref ref) => ref.watch(authRepositoryProvider).opciones(),
);

/// Datos del enlace de recuperación (`#/restablecer?token=…&email=…`) si la
/// app se abrió desde el correo; null en cualquier otro caso.
({String token, String email})? enlaceDeRecuperacion(Uri url) {
  final fragmento = url.fragment;
  if (!fragmento.startsWith('/restablecer')) {
    return null;
  }
  final parametros = Uri.tryParse(fragmento)?.queryParameters;
  final token = parametros?['token'];
  final email = parametros?['email'];
  if (token == null || token.isEmpty || email == null || email.isEmpty) {
    return null;
  }
  return (token: token, email: email);
}

class _MarcoRecuperacion extends StatelessWidget {
  const _MarcoRecuperacion({required this.titulo, required this.hijos});

  final String titulo;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: <Widget>[
                  const Center(child: EcoLogo(size: 72)),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  EcoCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: hijos,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «¿Olvidaste tu contraseña?»: pide el correo; la respuesta es siempre neutra.
class SolicitarRecuperacionScreen extends ConsumerStatefulWidget {
  const SolicitarRecuperacionScreen({super.key});

  @override
  ConsumerState<SolicitarRecuperacionScreen> createState() =>
      _SolicitarRecuperacionScreenState();
}

class _SolicitarRecuperacionScreenState
    extends ConsumerState<SolicitarRecuperacionScreen> {
  final _email = TextEditingController();
  bool _enviando = false;
  String? _mensaje;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'Ingresa un correo válido');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final mensaje = await ref
          .read(authRepositoryProvider)
          .solicitarRecuperacion(_email.text.trim());
      if (mounted) {
        setState(() => _mensaje = mensaje);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _MarcoRecuperacion(
      titulo: 'Recuperar contraseña',
      hijos: <Widget>[
        const Text(
          'Solo para administradores. Te enviaremos un enlace de un solo uso que vence en 60 minutos.',
        ),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Correo electrónico'),
          onSubmitted: (_) => _enviar(),
        ),
        if (_mensaje != null) Text(_mensaje!),
        if (_error != null)
          Text(_error!, style: TextStyle(color: scheme.error)),
        FilledButton(
          onPressed: _enviando ? null : _enviar,
          child: const Text('Enviar enlace'),
        ),
      ],
    );
  }
}

/// Pantalla a la que lleva el enlace del correo: elige la contraseña nueva.
class RestablecerConEnlaceScreen extends ConsumerStatefulWidget {
  const RestablecerConEnlaceScreen({
    required this.token,
    required this.email,
    super.key,
  });

  final String token;
  final String email;

  @override
  ConsumerState<RestablecerConEnlaceScreen> createState() =>
      _RestablecerConEnlaceScreenState();
}

class _RestablecerConEnlaceScreenState
    extends ConsumerState<RestablecerConEnlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _enviando = false;
  bool _listo = false;
  String? _error;

  @override
  void dispose() {
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .restablecerConEnlace(
            email: widget.email,
            token: widget.token,
            password: _nueva.text,
            confirmacion: _confirmacion.text,
          );
      if (mounted) {
        setState(() => _listo = true);
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _MarcoRecuperacion(
      titulo: 'Nueva contraseña',
      hijos: <Widget>[
        if (_listo) ...<Widget>[
          const Text('Contraseña restablecida. Ya puedes iniciar sesión.'),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((Route<void> r) => r.isFirst),
            child: const Text('Ir al inicio de sesión'),
          ),
        ] else
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: <Widget>[
                Text('Cuenta: ${widget.email}'),
                CampoPassword(
                  controller: _nueva,
                  label: 'Contraseña nueva (mínimo $largoMinimoPassword)',
                  validator: validarPasswordNueva,
                ),
                CampoPassword(
                  controller: _confirmacion,
                  label: 'Repite la contraseña nueva',
                  onSubmitted: _enviar,
                  validator: (String? v) =>
                      v != _nueva.text ? 'Las contraseñas no coinciden' : null,
                ),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: scheme.error)),
                FilledButton(
                  onPressed: _enviando ? null : _enviar,
                  child: const Text('Cambiar contraseña'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
