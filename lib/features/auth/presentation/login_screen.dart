import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../application/auth_notifier.dart';
import 'recuperacion_screens.dart';
import '../domain/auth_session.dart';

/// Login unificado: tras autenticar, la raíz de la app redirige según el rol.
/// Muestra el logo de Terranova y el formulario dentro de una tarjeta.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  /// Si no es null, el login espera el código de dos pasos.
  DesafioDosPasos? _desafio;
  final _codigoController = TextEditingController();
  bool _usarRecuperacion = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final desafio = await ref
          .read(authProvider.notifier)
          .login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            deviceName: kIsWeb ? 'ecoruta-web' : 'ecoruta-movil',
          );
      if (desafio != null && mounted) {
        setState(() {
          _desafio = desafio;
          _codigoController.clear();
        });
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _enviarCodigo() async {
    final desafio = _desafio;
    final codigo = _codigoController.text.trim();
    if (desafio == null || codigo.isEmpty) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref
          .read(authProvider.notifier)
          .completarDosPasos(
            desafio,
            codigo: _usarRecuperacion ? null : codigo,
            codigoRecuperacion: _usarRecuperacion ? codigo : null,
          );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          if (e.reiniciar) {
            _desafio = null;
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Widget _pasoDosPasos(ColorScheme scheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: <Widget>[
        Text(
          _usarRecuperacion
              ? 'Ingresa uno de tus códigos de recuperación.'
              : 'Ingresa el código de 6 dígitos de tu app autenticadora.',
        ),
        TextField(
          controller: _codigoController,
          autofocus: true,
          keyboardType: _usarRecuperacion
              ? TextInputType.text
              : TextInputType.number,
          decoration: InputDecoration(
            labelText: _usarRecuperacion ? 'Código de recuperación' : 'Código',
            prefixIcon: const Icon(Icons.shield_outlined),
          ),
          onSubmitted: (_) => _enviarCodigo(),
        ),
        if (_error != null)
          Text(_error!, style: TextStyle(color: scheme.error)),
        FilledButton(
          onPressed: _loading ? null : _enviarCodigo,
          child: const Text('Verificar'),
        ),
        TextButton(
          onPressed: () => setState(() {
            _usarRecuperacion = !_usarRecuperacion;
            _codigoController.clear();
            _error = null;
          }),
          child: Text(
            _usarRecuperacion
                ? 'Usar el código de la app'
                : 'Usar un código de recuperación',
          ),
        ),
        TextButton(
          onPressed: () => setState(() {
            _desafio = null;
            _error = null;
          }),
          child: const Text('Volver'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vencida = ref.watch(sesionVencidaProvider);
    final opciones = ref.watch(opcionesAuthProvider).value;
    final scheme = Theme.of(context).colorScheme;
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Center(child: EcoLogo(size: 96)),
                  const SizedBox(height: 12),
                  Text(
                    'EcoRuta Temuco',
                    textAlign: TextAlign.center,
                    style: textos.headlineMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Somos Terranova · Inicia sesión',
                    textAlign: TextAlign.center,
                    style: textos.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (vencida && _desafio == null) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Tu sesión venció. Inicia sesión de nuevo; lo que tenías pendiente de enviar se conserva.',
                        style: TextStyle(color: scheme.onSecondaryContainer),
                      ),
                    ),
                  ],
                  EcoCard(
                    padding: const EdgeInsets.all(24),
                    child: _desafio != null
                        ? _pasoDosPasos(scheme)
                        : Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const <String>[
                                    AutofillHints.username,
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: 'Correo electrónico',
                                    prefixIcon: Icon(
                                      Icons.mail_outline_rounded,
                                    ),
                                  ),
                                  validator: (String? value) =>
                                      (value == null || !value.contains('@'))
                                      ? 'Ingresa un correo válido'
                                      : null,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const <String>[
                                    AutofillHints.password,
                                  ],
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: 'Contraseña',
                                    prefixIcon: const Icon(
                                      Icons.lock_outline_rounded,
                                    ),
                                    suffixIcon: IconButton(
                                      tooltip: _obscure
                                          ? 'Mostrar contraseña'
                                          : 'Ocultar contraseña',
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                      ),
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                  validator: (String? value) =>
                                      (value == null || value.isEmpty)
                                      ? 'Ingresa tu contraseña'
                                      : null,
                                ),
                                if (_error != null) ...<Widget>[
                                  const SizedBox(height: 16),
                                  Text(
                                    _error!,
                                    style: TextStyle(color: scheme.error),
                                  ),
                                ],
                                const SizedBox(height: 24),
                                FilledButton(
                                  onPressed: _loading ? null : _submit,
                                  child: _loading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text('Ingresar'),
                                ),
                                if (opciones?.recuperacionPorCorreo ??
                                    false) ...<Widget>[
                                  const SizedBox(height: 8),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const SolicitarRecuperacionScreen(),
                                      ),
                                    ),
                                    child: const Text(
                                      '¿Olvidaste tu contraseña?',
                                    ),
                                  ),
                                ],
                              ],
                            ),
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
