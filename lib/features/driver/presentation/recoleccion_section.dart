import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../combustible/presentation/registrar_carga_dialog.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/ruta_activa_notifier.dart';
import '../application/sync_outbox_service.dart';
import 'cola_offline_widgets.dart';
import 'mi_ruta_section.dart';
import 'parada_widgets.dart';

/// Sección "Recolección": estado de la cola offline y lista de paradas para
/// registrar cada contenedor vaciado.
class RecoleccionSection extends ConsumerWidget {
  const RecoleccionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jornada = ref.watch(rutaActivaProvider);
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Center(
          child: Text(
            'Registro de recolección',
            style: textos.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Al marcar un punto como recolectado (contenedor vacío) se guarda al '
          'instante en el teléfono y se envía al servidor apenas haya señal.',
          style: textos.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        const SyncEstadoCard(),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => showRegistrarCargaDialog(context),
            icon: const Icon(Icons.local_gas_station_rounded),
            label: const Text('Registrar carga de combustible'),
          ),
        ),
        const SizedBox(height: 16),
        const RecoleccionesFallidasCard(),
        const AvisoColaRetenida(),
        jornada.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException
                ? e.message
                : 'No se pudo cargar la ruta.',
            onRetry: () => ref.invalidate(rutaActivaProvider),
          ),
          data: (JornadaChofer j) {
            final ruta = j.ruta;
            if (ruta == null) {
              return const SinRutaAsignada();
            }
            final enCurso = ruta.estado == EstadoRuta.enCurso;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (j.desdeCache) ...<Widget>[
                  const AvisoSinConexion(),
                  const SizedBox(height: 12),
                ],
                if (!enCurso)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      ruta.estado == EstadoRuta.pendienteUbicacion
                          ? 'Activa tu GPS en "Mi ruta" para preparar tu ruta.'
                          : ruta.estado == EstadoRuta.planificada
                          ? 'Inicia la ruta en "Mi ruta" para registrar recolecciones.'
                          : 'La ruta está ${ruta.estado.etiqueta.toLowerCase()}.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final Parada p in ruta.paradas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ParadaCard(parada: p, puedeRegistrar: enCurso),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Tarjeta con las recolecciones pendientes de envío y el botón para
/// sincronizar a mano.
class SyncEstadoCard extends ConsumerWidget {
  const SyncEstadoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sync = ref.watch(syncOutboxProvider);
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final alDia = sync.pendientes == 0;
    final detalle =
        sync.ultimoError ??
        (sync.ultimaSincronizacion == null
            ? 'Sin envíos en esta sesión.'
            : 'Última sincronización: ${horaLarga(sync.ultimaSincronizacion!)}');
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                alDia ? Icons.cloud_done_rounded : Icons.cloud_upload_rounded,
                color: alDia ? eco.exito : eco.pendiente,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  alDia
                      ? 'Todo sincronizado'
                      : '${sync.pendientes} registro(s) por sincronizar',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detalle,
            style: TextStyle(
              fontSize: 14,
              color: sync.ultimoError != null
                  ? scheme.error
                  : scheme.onSurfaceVariant,
            ),
          ),
          if (!alDia) ...<Widget>[
            const SizedBox(height: 12),
            sync.sincronizando
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    ),
                  )
                : OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(syncOutboxProvider.notifier).sincronizar(),
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Sincronizar ahora'),
                  ),
          ],
        ],
      ),
    );
  }
}
