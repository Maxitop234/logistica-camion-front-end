import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_logo.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/presentation/confirmar_cierre_sesion.dart';
import '../data/privacidad_repository.dart';
import '../domain/aviso_privacidad.dart';
import 'aviso_privacidad_widgets.dart';

/// Deber de información (Ley 21.719): antes de operar, el usuario lee el
/// aviso de privacidad vigente y acusa recibo. No es un consentimiento.
class AvisoPrivacidadScreen extends ConsumerStatefulWidget {
  const AvisoPrivacidadScreen({super.key});

  @override
  ConsumerState<AvisoPrivacidadScreen> createState() =>
      _AvisoPrivacidadScreenState();
}

class _AvisoPrivacidadScreenState extends ConsumerState<AvisoPrivacidadScreen> {
  bool _enviando = false;

  Future<void> _acusar(AvisoPrivacidad aviso) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _enviando = true);
    try {
      await ref.read(privacidadRepositoryProvider).acusarRecibo(aviso.version);
      await ref.read(authProvider.notifier).avisoPrivacidadAcusado();
    } on ApiException catch (e) {
      ref.invalidate(avisoPrivacidadProvider);
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final aviso = ref.watch(avisoPrivacidadProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: <Widget>[
                  const Center(child: EcoLogo(size: 72)),
                  Text(
                    aviso.value?.titulo ?? 'Aviso de privacidad',
                    textAlign: TextAlign.center,
                    style: textos.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Antes de continuar, lee cómo se tratan tus datos personales.',
                    textAlign: TextAlign.center,
                    style: textos.bodyMedium,
                  ),
                  EcoCard(
                    padding: const EdgeInsets.all(24),
                    child: aviso.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (Object e, StackTrace _) => ErrorRetry(
                        message: e is ApiException
                            ? e.message
                            : 'No se pudo cargar el aviso.',
                        onRetry: () => ref.invalidate(avisoPrivacidadProvider),
                      ),
                      data: (AvisoPrivacidad a) =>
                          AvisoPrivacidadContenido(aviso: a),
                    ),
                  ),
                  FilledButton(
                    onPressed: aviso.hasValue && !_enviando
                        ? () => _acusar(aviso.requireValue)
                        : null,
                    child: Text(_enviando ? 'Guardando...' : 'Entendido'),
                  ),
                  TextButton(
                    onPressed: () async {
                      if (await confirmarCierreDeSesion(context)) {
                        await ref.read(authProvider.notifier).logout();
                      }
                    },
                    child: const Text('Cerrar sesión'),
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
