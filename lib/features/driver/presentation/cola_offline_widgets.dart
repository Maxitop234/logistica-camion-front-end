import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/presentation/confirmar_cierre_sesion.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/ruta_activa_notifier.dart';
import '../application/sync_outbox_service.dart';

/// Cierra la sesión del chofer. Si quedan recolecciones sin enviar (o
/// rechazadas) avisa antes: se conservan en el teléfono y se envían cuando
/// esa misma cuenta vuelva a iniciar sesión.
Future<void> cerrarSesionChofer(BuildContext context, WidgetRef ref) async {
  final sync = ref.read(syncOutboxProvider);
  if (sync.pendientes == 0 && sync.fallidas.isEmpty) {
    if (await confirmarCierreDeSesion(context)) {
      await ref.read(authProvider.notifier).logout();
    }
    return;
  }
  final confirmar = await showEcoDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Hay registros sin enviar'),
      content: Text(
        [
          if (sync.pendientes > 0)
            '${sync.pendientes} registro(s) aún no llegan al servidor.',
          if (sync.fallidas.isNotEmpty)
            '${sync.fallidas.length} fue(ron) rechazada(s) y espera(n) tu '
                'decisión.',
          'Se guardan en este teléfono y se envían cuando vuelvas a iniciar '
              'sesión con esta misma cuenta. ¿Seguro que quieres cerrar sesión?',
        ].join('\n'),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Volver'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );
  if (confirmar == true) {
    await ref.read(authProvider.notifier).logout();
  }
}

/// Recolecciones que el servidor rechazó: cada una con su motivo, para
/// reintentarla o descartarla.
class RecoleccionesFallidasCard extends ConsumerWidget {
  const RecoleccionesFallidasCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallidas = ref.watch(syncOutboxProvider.select((s) => s.fallidas));
    if (fallidas.isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    final paradas =
        ref.watch(rutaActivaProvider).value?.ruta?.paradas ?? const <Parada>[];
    String nombre(PendingCollection f) {
      if (f.tipo == tipoCombustible) {
        return 'Carga de combustible';
      }
      for (final Parada p in paradas) {
        if (p.puntoId == f.puntoId) {
          return p.nombre;
        }
      }
      return 'Punto ${f.puntoId}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        color: scheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${fallidas.length} registro(s) no se pudieron enviar',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final PendingCollection f in fallidas) ...<Widget>[
                Text(
                  '${nombre(f)} · ${horaLarga(f.collectedAt)}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  f.ultimoError ?? 'El servidor no la aceptó.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onErrorContainer,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => ref
                          .read(syncOutboxProvider.notifier)
                          .reintentarFallida(f.syncUuid),
                      child: const Text('Reintentar'),
                    ),
                    TextButton(
                      onPressed: () => ref
                          .read(syncOutboxProvider.notifier)
                          .descartar(f.syncUuid),
                      child: const Text('Descartar'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso de recolecciones pendientes de otra cuenta retenidas en el teléfono.
class AvisoColaRetenida extends ConsumerWidget {
  const AvisoColaRetenida({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(syncOutboxProvider.select((s) => s.retenidas));
    if (n == 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: EcoCard(
        child: Text(
          'Hay $n registro(s) de otra cuenta guardados en este teléfono. '
          'Se enviarán cuando esa cuenta vuelva a iniciar sesión.',
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
