import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../licencia/presentation/licencia_estado_badge.dart';
import '../application/choferes_notifier.dart';
import '../domain/chofer.dart';
import 'chofer_form_dialog.dart';
import '../../importaciones/data/importaciones_repository.dart';
import '../../importaciones/presentation/importar_dialog.dart';
import 'chofer_licencia_dialog.dart';
import 'desactivar_chofer_dialog.dart';
import '../../privacidad/presentation/anonimizar_chofer_dialog.dart';

/// Mantenedor de choferes en grilla responsiva: listar, crear, editar, revisar
/// licencia, alternar disponibilidad operativa, dar de baja con motivos
/// predeterminados y reactivar manualmente.
class ChoferesScreen extends ConsumerStatefulWidget {
  const ChoferesScreen({super.key});

  @override
  ConsumerState<ChoferesScreen> createState() => _ChoferesScreenState();
}

class _ChoferesScreenState extends ConsumerState<ChoferesScreen> {
  final Set<int> _actualizandoDisponibilidad = <int>{};

  Future<void> _cambiarDisponibilidad(Chofer chofer, bool disponible) async {
    if (_actualizandoDisponibilidad.contains(chofer.id)) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _actualizandoDisponibilidad.add(chofer.id));
    try {
      await ref
          .read(choferesProvider.notifier)
          .cambiarDisponibilidad(chofer.id, disponible: disponible);
    } on ApiException catch (e) {
      if (mounted) {
        showEcoSnackBar(messenger, e.message, zoom: zoom);
      }
    } finally {
      if (mounted) {
        setState(() => _actualizandoDisponibilidad.remove(chofer.id));
      }
    }
  }

  Future<void> _desactivar(Chofer chofer) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirMotivoDesactivacionChofer(
      context,
      nombreChofer: chofer.nombre,
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref
          .read(choferesProvider.notifier)
          .desactivar(chofer.id, motivo: motivo);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  Future<void> _anonimizar(Chofer chofer) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final motivo = await pedirConfirmacionAnonimizar(
      context,
      nombreChofer: chofer.nombre,
    );
    if (motivo == null) {
      return;
    }
    try {
      await ref
          .read(choferesProvider.notifier)
          .anonimizar(chofer.id, motivo: motivo);
      showEcoSnackBar(messenger, 'Datos del chofer anonimizados.', zoom: zoom);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  Future<void> _reactivar(Chofer chofer) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final confirmado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Reactivar chofer'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            '¿Reactivar la cuenta de ${chofer.nombre}? '
            'Podrá volver a operar en la app de inmediato y se limpiará el '
            'estado de desactivación actual.',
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
      await ref.read(choferesProvider.notifier).reactivar(chofer.id);
      showEcoSnackBar(
        messenger,
        'Cuenta de ${chofer.nombre} reactivada.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    }
  }

  @override
  Widget build(BuildContext context) {
    final choferes = ref.watch(choferesProvider);

    return Column(
      children: <Widget>[
        EcoEncabezadoSeccion(
          titulo: 'Choferes',
          acciones: <Widget>[
            OutlinedButton.icon(
              onPressed: () async {
                if (await showImportarDialog(
                  context,
                  tipo: TipoImportacion.choferes,
                )) {
                  ref.invalidate(choferesProvider);
                }
              },
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('Importar'),
            ),
            FilledButton.icon(
              onPressed: () => showChoferFormDialog(context),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Nuevo chofer'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: choferes.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException ? e.message : 'No se pudo cargar.',
              onRetry: () => ref.invalidate(choferesProvider),
            ),
            data: (List<Chofer> lista) => lista.isEmpty
                ? const EcoEstadoVacio(mensaje: 'No hay choferes registrados.')
                : EcoCardGrid<Chofer>(
                    items: lista,
                    itemBuilder: (BuildContext context, Chofer chofer) =>
                        _ChoferCard(
                          chofer: chofer,
                          ocupadoDisponibilidad: _actualizandoDisponibilidad
                              .contains(chofer.id),
                          onToggleDisponible: (bool disponible) =>
                              _cambiarDisponibilidad(chofer, disponible),
                          onDarDeBaja: () => _desactivar(chofer),
                          onReactivar: () => _reactivar(chofer),
                          onAnonimizar: () => _anonimizar(chofer),
                          onRevisarLicencia: () =>
                              showChoferLicenciaDialog(context, chofer),
                          onEdit: () =>
                              showChoferFormDialog(context, chofer: chofer),
                        ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ChoferCard extends StatelessWidget {
  const _ChoferCard({
    required this.chofer,
    required this.ocupadoDisponibilidad,
    required this.onToggleDisponible,
    required this.onDarDeBaja,
    required this.onReactivar,
    required this.onAnonimizar,
    required this.onRevisarLicencia,
    required this.onEdit,
  });

  final Chofer chofer;
  final bool ocupadoDisponibilidad;
  final ValueChanged<bool> onToggleDisponible;
  final VoidCallback onDarDeBaja;
  final VoidCallback onReactivar;
  final VoidCallback onAnonimizar;
  final VoidCallback onRevisarLicencia;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final lic = chofer.licencia;
    final esInactivo = !chofer.isActive;
    // Misma regla que el generador: una ruta activa ocupa al chofer.
    final ruta = chofer.rutaActiva;

    final (String estadoTexto, Color bgEstado, Color fgEstado) = esInactivo
        ? ('Cuenta inactiva', scheme.errorContainer, scheme.onErrorContainer)
        : !chofer.disponible
        ? ('No disponible', eco.pendienteContenedor, eco.onPendienteContenedor)
        : ruta != null
        ? (
            ruta.enCurso
                ? 'En ruta #${ruta.id}'
                : ruta.pendiente
                ? 'Ruta #${ruta.id} pendiente de ubicación'
                : 'Ruta #${ruta.id} planificada',
            eco.pendienteContenedor,
            eco.onPendienteContenedor,
          )
        : ('Disponible', eco.exitoContenedor, eco.onExitoContenedor);

    final String? notaDisponibilidad = esInactivo
        ? 'Cuenta inactiva'
        : ocupadoDisponibilidad
        ? 'Actualizando...'
        : ruta != null
        ? 'Tiene ${ruta.descripcion}: no se le pueden generar rutas'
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
                // 1. Cabecera: EcoChoferAvatar + nombre/correo + menú de baja.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Opacity(
                      opacity: esInactivo ? 0.6 : 1,
                      child: EcoChoferAvatar(
                        config: chofer.avatar,
                        size: 52,
                        semanticLabel: 'Avatar de ${chofer.nombre}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            chofer.nombre,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: esInactivo
                                  ? scheme.onSurfaceVariant
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            chofer.email,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!chofer.anonimizado)
                      PopupMenuButton<String>(
                        tooltip: 'Más acciones ${chofer.nombre}',
                        icon: const Icon(Icons.more_vert_rounded),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onSelected: (String accion) {
                          if (accion == 'baja') {
                            onDarDeBaja();
                          } else if (accion == 'anonimizar') {
                            onAnonimizar();
                          }
                        },
                        itemBuilder: (BuildContext ctx) =>
                            <PopupMenuEntry<String>>[
                              if (esInactivo)
                                PopupMenuItem<String>(
                                  value: 'anonimizar',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.no_accounts_outlined,
                                        color: scheme.error,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        'Anonimizar datos',
                                        style: TextStyle(
                                          color: scheme.error,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (!esInactivo)
                                PopupMenuItem<String>(
                                  value: 'baja',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.person_off_outlined,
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
                const SizedBox(height: 12),
                // 2. Cuerpo estructurado: chips de estado, licencia y PDF.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _ChipEtiqueta(
                      texto: estadoTexto,
                      fondo: bgEstado,
                      colorTexto: fgEstado,
                    ),
                    _ChipEtiqueta(
                      texto: 'Licencia ${chofer.claseEtiqueta}',
                      fondo: scheme.secondaryContainer,
                      colorTexto: scheme.onSecondaryContainer,
                    ),
                    LicenciaEstadoBadge(licencia: lic),
                    if (lic.borradoHabilitado)
                      _ChipEtiqueta(
                        texto: 'Borrado habilitado',
                        fondo: eco.pendienteContenedor,
                        colorTexto: eco.onPendienteContenedor,
                      ),
                  ],
                ),
                Divider(height: 22, color: scheme.outlineVariant),
                EcoDatoFila(
                  icon: Icons.local_shipping_outlined,
                  etiqueta: 'Camión',
                  valor: chofer.camionPatente ?? 'Sin asignar',
                ),
                const SizedBox(height: 12),
                EcoDisponibilidadSwitch(
                  value: chofer.isActive && chofer.disponible,
                  tooltip: 'Disponibilidad ${chofer.nombre}',
                  notaEstado: notaDisponibilidad,
                  onChanged: (!esInactivo && !ocupadoDisponibilidad)
                      ? onToggleDisponible
                      : null,
                ),
                if (esInactivo &&
                    chofer.motivoDesactivacion != null) ...<Widget>[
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
                          child: Text(
                            'Motivo desactivación: ${chofer.motivoDesactivacion}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: scheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            // 3. Pie: Reactivar (si inactivo), Licencia y Editar.
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  if (esInactivo && !chofer.anonimizado)
                    FilledButton.icon(
                      onPressed: onReactivar,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Reactivar'),
                    ),
                  LicenciaEstadoButton(
                    licencia: lic,
                    onPressed: onRevisarLicencia,
                  ),
                  if (!chofer.anonimizado)
                    Tooltip(
                      message: 'Editar ${chofer.nombre}',
                      child: FilledButton.tonalIcon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipEtiqueta extends StatelessWidget {
  const _ChipEtiqueta({
    required this.texto,
    required this.fondo,
    required this.colorTexto,
  });

  final String texto;
  final Color fondo;
  final Color colorTexto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: colorTexto,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
    );
  }
}
