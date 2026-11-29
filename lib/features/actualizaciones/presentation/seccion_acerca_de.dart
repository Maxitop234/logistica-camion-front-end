import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/widgets/eco_card.dart';
import '../application/aviso_version.dart';
import 'aviso_version_dialog.dart';

/// «Acerca de la app»: versión instalada y búsqueda manual de actualizaciones.
/// Solo aparece donde se conoce la versión instalada (el APK).
class SeccionAcercaDe extends ConsumerStatefulWidget {
  const SeccionAcercaDe({super.key});

  @override
  ConsumerState<SeccionAcercaDe> createState() => _SeccionAcercaDeState();
}

class _SeccionAcercaDeState extends ConsumerState<SeccionAcercaDe> {
  bool _buscando = false;

  Future<void> _buscar(String instalada) async {
    if (_buscando) {
      return;
    }
    setState(() => _buscando = true);
    final mensajes = ScaffoldMessenger.of(context);
    final abrir = ref.read(abrirEnlaceExternoProvider);
    try {
      final nueva = await ref.read(comprobarVersionProvider)();
      if (!mounted) {
        return;
      }
      setState(() => _buscando = false);
      if (nueva == null) {
        mensajes.showSnackBar(
          SnackBar(content: Text('Tienes la última versión ($instalada)')),
        );
      } else {
        await ofrecerVersion(context, nueva, abrir);
      }
    } on Exception {
      if (!mounted) {
        return;
      }
      setState(() => _buscando = false);
      mensajes.showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo comprobar. Revisa tu conexión e inténtalo de nuevo',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final instalada = ref.watch(versionInstaladaProvider);
    if (instalada == null) {
      return const SizedBox.shrink();
    }
    final numero = ref.watch(numeroCompilacionProvider);
    final textos = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: EcoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Acerca de la app',
              style: textos.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              numero.isEmpty
                  ? 'Versión $instalada'
                  : 'Versión $instalada ($numero)',
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _buscando ? null : () => _buscar(instalada),
              icon: _buscando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.system_update_outlined),
              label: const Text('Buscar actualizaciones'),
            ),
          ],
        ),
      ),
    );
  }
}
