import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/motivo_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/theme/eco_colors.dart';
import '../../desvios/presentation/calles_problematicas_card.dart';
import '../application/ruta_resaltada_notifier.dart';
import '../application/rutas_notifier.dart';
import '../domain/planta.dart';
import '../domain/ruta_activa.dart';
import 'mapa_extremos.dart';
import 'planificador_rutas_screen.dart';
import 'ruta_detalle.dart';
import '../../../core/format/zona_horaria.dart';

/// Sección "Rutas" del administrador: generador de rutas dinámicas y
/// despacho/supervisión de las rutas del día.
class RutasSection extends StatelessWidget {
  const RutasSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GeneradorRutaCard(),
        SizedBox(height: 20),
        ListadoRutas(),
        SizedBox(height: 20),
        CallesProblematicasCard(),
      ],
    );
  }
}

String _fechaVisible(DateTime f) => fechaCorta(fechaApi(f));

/// Fecha de la ruta nueva y acceso al planificador.
class GeneradorRutaCard extends ConsumerWidget {
  const GeneradorRutaCard({super.key});

  Future<void> _elegirFecha(BuildContext context, WidgetRef ref) async {
    final actual = ref.read(filtroRutasProvider).fecha;
    final hoy = hoyNegocio();
    final primera = DateTime(hoy.year, hoy.month, hoy.day);
    final elegida = await showEcoDatePicker(
      context: context,
      initialDate: actual.isBefore(primera) ? primera : actual,
      // No se generan rutas para días que ya pasaron.
      firstDate: primera,
      lastDate: DateTime(hoy.year + 1, 12, 31),
    );
    if (elegida != null) {
      ref.read(filtroRutasProvider.notifier).fecha(elegida);
    }
  }

  Future<void> _planificar(
    BuildContext context,
    WidgetRef ref,
    DateTime fecha,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final resaltada = ref.read(rutaResaltadaProvider.notifier);
    final creadas = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute<List<int>>(
        builder: (_) => PlanificadorRutasScreen(fecha: fecha),
      ),
    );
    if (creadas != null && creadas.isNotEmpty) {
      resaltada.resaltar(creadas.first);
      showEcoSnackBar(
        messenger,
        creadas.length == 1
            ? 'Se creó la ruta #${creadas.first}.'
            : 'Se crearon ${creadas.length} rutas.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final fecha = ref.watch(filtroRutasProvider).fecha;
    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Generador de rutas dinámicas',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Solo se incluyen puntos con llenado Alto y Lleno; el orden y el '
            'recorrido por calles se optimizan con OpenStreetMap (OSRM). Sin '
            'GPS reciente del chofer, la ruta queda pendiente de ubicación.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _elegirFecha(context, ref),
            icon: const Icon(Icons.event_rounded),
            label: Text('Fecha de la ruta nueva: ${_fechaVisible(fecha)}'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _planificar(context, ref, fecha),
            icon: const Icon(Icons.alt_route_rounded),
            label: const Text('Generar ruta'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _planificar(context, ref, fecha),
            icon: const Icon(Icons.groups_rounded),
            label: const Text('Generar rutas para varios choferes'),
          ),
        ],
      ),
    );
  }
}

/// Todas las rutas, sin importar la fecha: primero las en curso y
/// planificadas (completas, con sus acciones) y después las completadas y
/// canceladas más recientes en una línea, con "Ver más". Filtro por estado.
class ListadoRutas extends ConsumerWidget {
  const ListadoRutas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroRutasProvider);
    final rutas = ref.watch(rutasProvider);
    final titulo = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w800);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Rutas',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final EstadoRuta? e in <EstadoRuta?>[
              null,
              ...EstadoRuta.values,
            ])
              ChoiceChip(
                label: Text(e?.etiqueta ?? 'Todas'),
                selected: filtro.estado == e,
                onSelected: (_) =>
                    ref.read(filtroRutasProvider.notifier).estado(e),
              ),
          ],
        ),
        const SizedBox(height: 12),
        rutas.when(
          skipLoadingOnReload: true,
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException ? e.message : 'No se pudo cargar.',
            onRetry: () => ref.invalidate(rutasProvider),
          ),
          data: (ListadoRutasDatos r) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (r.vacio)
                const EcoEstadoVacio(
                  mensaje: 'No hay rutas.',
                  icono: Icons.route_outlined,
                ),
              for (final RutaActiva ruta in r.activas)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RutaResumenCard(ruta: ruta),
                ),
              if (r.cerradas.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text('Completadas y canceladas', style: titulo),
                const SizedBox(height: 6),
                EcoCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: <Widget>[
                      for (final RutaActiva ruta in r.cerradas)
                        _RutaCerradaFila(ruta: ruta),
                    ],
                  ),
                ),
              ],
              if (r.hayMasCerradas)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: () =>
                          ref.read(filtroRutasProvider.notifier).verMas(),
                      icon: const Icon(Icons.expand_more_rounded),
                      label: const Text('Ver más'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Una ruta completada o cancelada en una línea; al tocarla abre el detalle.
class _RutaCerradaFila extends StatelessWidget {
  const _RutaCerradaFila({required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motivo = ruta.estado == EstadoRuta.cancelada
        ? ruta.motivoCancelacion
        : null;
    return ListTile(
      dense: true,
      minVerticalPadding: 10,
      leading: Icon(
        ruta.estado == EstadoRuta.cancelada
            ? Icons.cancel_outlined
            : Icons.check_circle_outline_rounded,
        color: scheme.onSurfaceVariant,
      ),
      title: Text(
        '#${ruta.id} · ${ruta.estado.etiqueta} · '
        '${ruta.choferNombre ?? 'Sin chofer'} · '
        '${ruta.camionPatente ?? 'Sin camión'} · '
        '${fechaCorta(ruta.fechaProgramada)}',
        style: const TextStyle(fontSize: 14),
      ),
      subtitle: (motivo ?? '').isEmpty ? null : Text('Motivo: $motivo'),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => mostrarDetalleRuta(context, ruta),
    );
  }
}

/// Abre el detalle de [ruta] (mapa y paradas) en un diálogo.
void mostrarDetalleRuta(BuildContext context, RutaActiva ruta) {
  showEcoDialog<void>(
    context: context,
    builder: (BuildContext ctx) => Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 8, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Ruta #${ruta.id} · ${ruta.estado.etiqueta}',
                      style: Theme.of(ctx).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: RutaDetalle(ruta: ruta),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RutaResumenCard extends ConsumerStatefulWidget {
  const _RutaResumenCard({required this.ruta});

  final RutaActiva ruta;

  @override
  ConsumerState<_RutaResumenCard> createState() => _RutaResumenCardState();
}

class _RutaResumenCardState extends ConsumerState<_RutaResumenCard> {
  RutaActiva get ruta => widget.ruta;
  bool _desplazado = false;

  void _verDetalle(BuildContext context) => mostrarDetalleRuta(context, ruta);

  Future<void> _elegirOrigen(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final punto = await elegirEnMapa(context, titulo: 'Origen de la ruta');
    if (punto == null) {
      return;
    }
    try {
      await ref.read(rutasProvider.notifier).elegirOrigen(ruta.id, punto);
      showEcoSnackBar(messenger, 'Ruta #${ruta.id} calculada.');
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message);
    }
  }

  Future<void> _cancelar(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final motivo = await pedirMotivoDesactivacion(
      context,
      titulo: 'Cancelar la ruta #${ruta.id}',
      mensaje:
          'Las paradas ya recolectadas se conservan y las pendientes quedan '
          'libres para otras rutas. El camión vuelve a estar disponible y el '
          'chofer verá el aviso con el motivo.',
      textoConfirmar: 'Cancelar ruta',
      textoVacio: 'Indica el motivo de la cancelación',
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref.read(rutasProvider.notifier).cancelar(ruta.id, motivo);
      messenger.showSnackBar(
        SnackBar(content: Text('Ruta #${ruta.id} cancelada.')),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = ruta.totalParadas;
    final resaltada = ref.watch(rutaResaltadaProvider) == ruta.id;
    if (resaltada && !_desplazado) {
      _desplazado = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Scrollable.ensureVisible(
            context,
            duration: const Duration(milliseconds: 400),
            alignment: 0.1,
          );
        }
      });
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
        border: Border.all(
          width: 3,
          color: resaltada ? scheme.primary : Colors.transparent,
        ),
      ),
      child: EcoCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  'Ruta #${ruta.id}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                EcoStatusBadge(
                  label: ruta.estado.etiqueta,
                  ok:
                      ruta.estado == EstadoRuta.completada ||
                      ruta.estado == EstadoRuta.enCurso,
                ),
                Text(
                  fechaCorta(ruta.fechaProgramada),
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${ruta.camionPatente ?? 'Sin camión'} · '
              '${ruta.choferNombre ?? 'Sin chofer'}',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
            if (ruta.paradas.isNotEmpty && total > 0) ...<Widget>[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ruta.recolectadas / total,
                  minHeight: 8,
                  backgroundColor: scheme.surfaceContainerHighest,
                  semanticsLabel: 'Avance de la ruta ${ruta.id}',
                ),
              ),
            ],
            const SizedBox(height: 10),
            ResumenRutaChips(ruta: ruta),
            const SizedBox(height: 6),
            Text(
              textoExtremos(ruta),
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
            if (ruta.seleccion case final SeleccionRuta s
                when ruta.estado == EstadoRuta.pendienteUbicacion &&
                    ruta.totalParadas == 0) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Elegirá hasta ${s.cantidad} puntos '
                '(${s.criterio.toLowerCase()}) cuando se conozca el origen.',
                style: const TextStyle(fontSize: 14),
              ),
            ],
            if (ruta.avisoSeleccion case final String aviso) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                aviso,
                style: TextStyle(fontSize: 14, color: context.eco.pendiente),
              ),
            ],
            if (ruta.estado == EstadoRuta.cancelada &&
                (ruta.motivoCancelacion ?? '').isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Motivo: ${ruta.motivoCancelacion}',
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _verDetalle(context),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Ver detalle'),
                ),
                if (ruta.estado == EstadoRuta.pendienteUbicacion)
                  FilledButton.tonalIcon(
                    onPressed: () => _elegirOrigen(context),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Elegir origen manualmente'),
                  ),
                if (ruta.estado == EstadoRuta.pendienteUbicacion ||
                    ruta.estado == EstadoRuta.planificada ||
                    ruta.estado == EstadoRuta.enCurso)
                  OutlinedButton.icon(
                    onPressed: () => _cancelar(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar ruta'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
