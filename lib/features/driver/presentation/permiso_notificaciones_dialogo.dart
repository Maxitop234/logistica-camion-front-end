import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../data/permiso_notificaciones.dart';

const String _claveYaPedido = 'permiso_notificaciones_pedido';

/// Dónde se activan las notificaciones si no se dio el permiso.
const String rutaAjustesNotificaciones =
    'Ajustes → Aplicaciones → EcoRuta Temuco → Notificaciones';

/// Antes de la primera ruta, explica para qué sirven las notificaciones y pide
/// el permiso. Se pregunta una sola vez y nunca impide continuar.
Future<void> asegurarPermisoNotificaciones(
  BuildContext context,
  WidgetRef ref,
) async {
  final permiso = ref.read(permisoNotificacionesProvider);
  final prefs = ref.read(sharedPreferencesProvider);
  if (prefs.getBool(_claveYaPedido) ?? false) {
    return;
  }
  if (await permiso.activas() != false || !context.mounted) {
    return;
  }
  final acepta = await showEcoDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Aviso de ruta'),
      content: const Text(
        'Con las notificaciones activas verás un aviso mientras la app envía '
        'tu ubicación durante la ruta.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Permitir'),
        ),
      ],
    ),
  );
  await prefs.setBool(_claveYaPedido, true);
  final concedido = (acepta ?? false) && (await permiso.solicitar() ?? false);
  if (concedido || !context.mounted) {
    return;
  }
  final gps = ref.read(gpsLocationSourceProvider);
  await showEcoDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Notificaciones desactivadas'),
      content: const Text(
        'Puedes seguir con tu ruta. Para activarlas ve a '
        '$rutaAjustesNotificaciones.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () async {
            await gps.abrirAjustes();
          },
          child: const Text('Abrir ajustes'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
}

final _notificacionesActivasProvider = FutureProvider.autoDispose<bool?>(
  (Ref ref) => ref.watch(permisoNotificacionesProvider).activas(),
);

/// Tarjeta de Configuración que solo aparece con las notificaciones apagadas.
class SeccionNotificaciones extends ConsumerWidget {
  /// Crea la tarjeta.
  const SeccionNotificaciones({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(_notificacionesActivasProvider).value != false) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: EcoCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_off_outlined),
          title: const Text('Notificaciones desactivadas'),
          subtitle: const Text('Actívalas en $rutaAjustesNotificaciones.'),
          trailing: const Icon(Icons.open_in_new_rounded),
          onTap: () async {
            await ref.read(gpsLocationSourceProvider).abrirAjustes();
          },
        ),
      ),
    );
  }
}
