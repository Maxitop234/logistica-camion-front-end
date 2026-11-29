import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_camion_icon.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../combustible/presentation/cargas_camion_dialog.dart';
import '../../licencia/domain/licencia_chofer.dart';
import '../application/camiones_notifier.dart';
import '../domain/arriendo.dart';
import '../domain/camion.dart';
import 'camion_form_dialog.dart';
import '../../importaciones/data/importaciones_repository.dart';
import '../../importaciones/presentation/importar_dialog.dart';
import 'camiones_masivo_dialog.dart';
import 'desactivar_camion_dialog.dart';

/// Mantenedor de camiones en grilla responsiva: listar, crear, editar,
/// alternar disponibilidad operativa, dar de baja con motivos predeterminados
/// y reactivar.
class CamionesScreen extends ConsumerStatefulWidget {
  const CamionesScreen({super.key});

  @override
  ConsumerState<CamionesScreen> createState() => _CamionesScreenState();
}

class _CamionesScreenState extends ConsumerState<CamionesScreen> {
  final Set<int> _actualizandoDisponibilidad = <int>{};

  Future<void> _cambiarDisponibilidad(Camion camion, bool disponible) async {
    if (_actualizandoDisponibilidad.contains(camion.id)) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _actualizandoDisponibilidad.add(camion.id));
    try {
      await ref
          .read(camionesProvider.notifier)
          .cambiarDisponibilidad(camion.id, disponible: disponible);
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _actualizandoDisponibilidad.remove(camion.id));
      }
    }
  }

  Future<void> _desactivar(Camion camion) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirMotivoDesactivacionCamion(
      context,
      patente: camion.patente,
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref
          .read(camionesProvider.notifier)
          .desactivar(camion.id, motivo: motivo);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  Future<void> _reactivar(Camion camion) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Reactivar camión'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            '¿Reactivar el camión ${camion.patente} y dejarlo en estado '
            'disponible?',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reactivar'),
          ),
        ],
      ),
    );
    if (confirmado != true) {
      return;
    }
    try {
      await ref.read(camionesProvider.notifier).reactivar(camion.id);
      showEcoSnackBar(
        messenger,
        'Camión ${camion.patente} reactivado como disponible.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final camiones = ref.watch(camionesProvider);

    return Column(
      children: <Widget>[
        EcoEncabezadoSeccion(
          titulo: 'Camiones',
          acciones: <Widget>[
            OutlinedButton.icon(
              onPressed: () async {
                if (await showImportarDialog(
                  context,
                  tipo: TipoImportacion.camiones,
                )) {
                  ref.invalidate(camionesProvider);
                }
              },
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Importar'),
            ),
            OutlinedButton.icon(
              onPressed: (camiones.value?.isEmpty ?? true)
                  ? null
                  : () => showCamionesMasivoDialog(
                      context,
                      camiones: camiones.value!,
                    ),
              icon: const Icon(Icons.checklist_rounded),
              label: const Text('Capacidad y arriendo'),
            ),
            FilledButton.icon(
              onPressed: () => showCamionFormDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Nuevo camión'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: camiones.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException ? e.message : 'No se pudo cargar.',
              onRetry: () => ref.invalidate(camionesProvider),
            ),
            data: (List<Camion> lista) => lista.isEmpty
                ? const EcoEstadoVacio(mensaje: 'No hay camiones registrados.')
                : EcoCardGrid<Camion>(
                    items: lista,
                    itemBuilder: (BuildContext context, Camion camion) =>
                        _CamionCard(
                          camion: camion,
                          ocupadoDisponibilidad: _actualizandoDisponibilidad
                              .contains(camion.id),
                          onToggleDisponible: (bool disponible) =>
                              _cambiarDisponibilidad(camion, disponible),
                          onDarDeBaja: () => _desactivar(camion),
                          onReactivar: () => _reactivar(camion),
                          onEdit: () =>
                              showCamionFormDialog(context, camion: camion),
                        ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _CamionCard extends StatelessWidget {
  const _CamionCard({
    required this.camion,
    required this.ocupadoDisponibilidad,
    required this.onToggleDisponible,
    required this.onDarDeBaja,
    required this.onReactivar,
    required this.onEdit,
  });

  final Camion camion;
  final bool ocupadoDisponibilidad;
  final ValueChanged<bool> onToggleDisponible;
  final VoidCallback onDarDeBaja;
  final VoidCallback onReactivar;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final esInactivo = camion.estadoOperativo == 'inactivo';
    final esEnRuta = camion.estadoOperativo == 'en_ruta';
    final estaDisponible = camion.estadoOperativo == 'disponible';
    final puedeAlternarDisponibilidad =
        !esInactivo && !esEnRuta && !ocupadoDisponibilidad;

    final (
      Color bgEstado,
      Color fgEstado,
      IconData iconoEstado,
    ) = switch (camion.estadoOperativo) {
      'disponible' => (
        eco.exitoContenedor,
        eco.onExitoContenedor,
        Icons.check_circle_outline_rounded,
      ),
      'en_ruta' => (
        eco.infoContenedor,
        eco.onInfoContenedor,
        Icons.alt_route_rounded,
      ),
      'mantenimiento' => (
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.build_outlined,
      ),
      _ => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.pause_circle_outline_rounded,
      ),
    };

    final String? notaDisponibilidad = esInactivo
        ? 'Camión dado de baja'
        : esEnRuta
        ? 'Bloqueado en ruta'
        : ocupadoDisponibilidad
        ? 'Actualizando...'
        : null;

    return Card(
      color: esInactivo
          ? scheme.surfaceContainer.withValues(alpha: 0.78)
          : null,
      shape: esInactivo
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radioTarjeta),
              side: BorderSide(
                color: scheme.error.withValues(alpha: 0.45),
                width: 1.3,
              ),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 1. Cabecera: ilustración fija + patente + menú de baja.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Opacity(
                      opacity: esInactivo ? 0.6 : 1,
                      child: const EcoCamionIcon(size: 52),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: scheme.outlineVariant,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            camion.patente,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              letterSpacing: 0.8,
                              color: esInactivo
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!esInactivo)
                      PopupMenuButton<String>(
                        tooltip: 'Más acciones ${camion.patente}',
                        icon: const Icon(Icons.more_vert_rounded),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onSelected: (String accion) {
                          if (accion == 'baja') {
                            onDarDeBaja();
                          } else if (accion == 'combustible') {
                            showCargasCamionDialog(
                              context,
                              camionId: camion.id,
                              patente: camion.patente,
                            );
                          }
                        },
                        itemBuilder: (BuildContext ctx) =>
                            <PopupMenuEntry<String>>[
                              const PopupMenuItem<String>(
                                value: 'combustible',
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.local_gas_station_outlined,
                                      size: 20,
                                    ),
                                    SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        'Combustible',
                                        style: TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'baja',
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      Icons.block_rounded,
                                      color: scheme.error,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Dar de baja',
                                      style: TextStyle(
                                        color: scheme.error,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                // 2. Cuerpo estructurado: marca/modelo/año, estado y detalles.
                Text(
                  '${camion.marca} ${camion.modelo}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: esInactivo ? scheme.onSurfaceVariant : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Año ${camion.anio}',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bgEstado,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(iconoEstado, size: 16, color: fgEstado),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          estadosOperativos[camion.estadoOperativo] ??
                              camion.estadoOperativo,
                          style: TextStyle(
                            color: fgEstado,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 22, color: scheme.outlineVariant),
                EcoDatoFila(
                  icon: Icons.scale_outlined,
                  etiqueta: 'Capacidad',
                  valor: '${camion.capacidadKg.toStringAsFixed(0)} kg',
                ),
                const SizedBox(height: 8),
                EcoDatoFila(
                  icon: Icons.person_outline_rounded,
                  etiqueta: 'Chofer',
                  valor: camion.choferNombre ?? 'Sin asignar',
                ),
                const SizedBox(height: 8),
                EcoDatoFila(
                  icon: Icons.request_quote_outlined,
                  etiqueta: 'Arrendado',
                  valor: !camion.arrendado
                      ? 'No (propio)'
                      : camion.arriendoMonto == null
                      ? 'Sí'
                      : 'Sí · ${pesos(camion.arriendoMonto!)}/'
                            '${camion.arriendoPeriodo.unidad}',
                ),
                if (camion.rendimientoKmL != null) ...<Widget>[
                  const SizedBox(height: 8),
                  EcoDatoFila(
                    icon: Icons.local_gas_station_outlined,
                    etiqueta: 'Rendimiento',
                    valor: '${camion.rendimientoKmL!.toStringAsFixed(1)} km/L',
                  ),
                ],
                const SizedBox(height: 12),
                EcoDisponibilidadSwitch(
                  value: estaDisponible,
                  tooltip: 'Disponibilidad ${camion.patente}',
                  notaEstado: notaDisponibilidad,
                  onChanged: puedeAlternarDisponibilidad
                      ? onToggleDisponible
                      : null,
                ),
                if (esInactivo &&
                    camion.motivoDesactivacion != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: scheme.onErrorContainer,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Motivo de baja: ${camion.motivoDesactivacion}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onErrorContainer,
                                ),
                              ),
                              if (camion.desactivadoEn != null) ...<Widget>[
                                const SizedBox(height: 2),
                                Text(
                                  'Fecha: ${fechaHoraLocal(camion.desactivadoEn!)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: scheme.onErrorContainer,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            // 3. Pie: Reactivar (si inactivo) + Editar (ambos ≥ 48×48 px).
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: esInactivo
                  ? Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        FilledButton.icon(
                          onPressed: onReactivar,
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: const Text('Reactivar'),
                        ),
                        Tooltip(
                          message: 'Editar ${camion.patente}',
                          child: OutlinedButton.icon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                        ),
                      ],
                    )
                  : SizedBox(
                      width: double.infinity,
                      child: Tooltip(
                        message: 'Editar ${camion.patente}',
                        child: OutlinedButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
