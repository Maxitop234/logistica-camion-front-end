import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' show Marker;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/config/app_config.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../../core/providers.dart';
import '../../navegacion/domain/google_maps_url.dart';
import '../../navegacion/domain/geo.dart';
import '../../navegacion/presentation/capa_ruta_navegacion.dart';
import '../../navegacion/presentation/marcadores_navegacion.dart';
import '../../navegacion/presentation/navegacion_screen.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../puntos/presentation/punto_detalle_dialog.dart';
import '../../puntos/presentation/punto_form_dialog.dart';
import '../../rutas/domain/estado_llenado.dart';
import '../../rutas/domain/polyline.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../../rutas/domain/trayecto.dart';
import '../../rutas/presentation/mapa_extremos.dart';
import '../../navegacion/application/simulador_notifier.dart';
import 'permiso_notificaciones_dialogo.dart';
import '../application/location_broadcaster_notifier.dart';
import '../application/ruta_activa_notifier.dart';
import '../data/gps_location_source.dart';
import '../application/sync_outbox_service.dart';
import 'cola_offline_widgets.dart';
import 'parada_widgets.dart';

/// Sección "Mi ruta": resumen de la ruta del día, siguiente parada, mapa
/// interactivo y estado de la transmisión GPS.
class MiRutaSection extends ConsumerWidget {
  const MiRutaSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jornada = ref.watch(rutaActivaProvider);
    return jornada.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (Object e, StackTrace _) => Padding(
        padding: const EdgeInsets.all(24),
        child: ErrorRetry(
          message: e is ApiException ? e.message : 'No se pudo cargar la ruta.',
          onRetry: () => ref.invalidate(rutaActivaProvider),
        ),
      ),
      data: (JornadaChofer j) {
        final ruta = j.ruta;
        if (ruta == null) {
          return const SinRutaAsignada();
        }
        if (ruta.estado == EstadoRuta.pendienteUbicacion) {
          return Column(
            children: <Widget>[
              const RecoleccionesFallidasCard(),
              if (j.desdeCache) ...<Widget>[
                const AvisoSinConexion(),
                const SizedBox(height: 12),
              ],
              // Sin puntos reservados la ruta es automática: se eligen al
              // llegar la primera ubicación.
              _RutaPendienteCard(automatica: ruta.paradas.isEmpty),
              if (ruta.paradas.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                _SeccionDesplegable(
                  icono: Icons.format_list_numbered_rounded,
                  titulo: 'Puntos reservados (${ruta.paradas.length})',
                  child: _TodasLasParadas(ruta: ruta, sinOrden: true),
                ),
              ],
            ],
          );
        }
        final siguiente = ruta.siguienteParada;
        return Column(
          children: <Widget>[
            const RecoleccionesFallidasCard(),
            if (j.desdeCache) ...<Widget>[
              const AvisoSinConexion(),
              const SizedBox(height: 12),
            ],
            _EncabezadoRuta(ruta: ruta),
            if (siguiente != null &&
                ruta.estado != EstadoRuta.completada) ...<Widget>[
              const SizedBox(height: 16),
              _SiguienteParadaCard(
                parada: siguiente,
                puedeRegistrar: ruta.estado == EstadoRuta.enCurso,
              ),
            ],
            const SizedBox(height: 16),
            _MapaRutaCard(ruta: ruta),
            const SizedBox(height: 16),
            _SeccionDesplegable(
              icono: Icons.info_outline_rounded,
              titulo: 'Detalles de la ruta',
              child: _DetallesRuta(ruta: ruta),
            ),
            const SizedBox(height: 12),
            _SeccionDesplegable(
              icono: Icons.format_list_numbered_rounded,
              titulo: 'Todas las paradas',
              child: _TodasLasParadas(ruta: ruta),
            ),
            const SizedBox(height: 12),
            const _SeccionDesplegable(
              icono: Icons.satellite_alt_rounded,
              titulo: 'GPS y dispositivo',
              child: _TransmisionGpsCard(),
            ),
            const SizedBox(height: 12),
            _SeccionDesplegable(
              icono: Icons.more_horiz_rounded,
              titulo: 'Más acciones',
              child: _MasAcciones(ruta: ruta),
            ),
          ],
        );
      },
    );
  }
}

/// Ruta a la espera de la posición del chofer para calcular el recorrido.
class _RutaPendienteCard extends ConsumerWidget {
  const _RutaPendienteCard({required this.automatica});

  /// La ruta aún no tiene puntos.
  final bool automatica;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EcoCard(
      child: Column(
        spacing: 12,
        children: <Widget>[
          const Icon(Icons.location_searching_rounded, size: 40),
          Text(
            automatica
                ? 'Tu ruta se armará cuando actives el GPS'
                : 'Activa tu GPS para ordenar tu ruta',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            '${automatica ? 'Se usa tu ubicación una vez, como punto de partida, para elegir y ordenar las paradas.' : 'El orden de los puntos reservados se calculará con tu ubicación GPS, que se usa una vez como punto de partida.'} '
            'El seguimiento comienza recién al iniciar la ruta.',
            textAlign: TextAlign.center,
          ),
          FilledButton.icon(
            style: _estiloAccionPrincipal,
            icon: const Icon(Icons.my_location_rounded),
            label: const Text('Activar GPS'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final permiso = await ref
                  .read(locationBroadcasterProvider.notifier)
                  .activarParaRutaPendiente();
              if (permiso != EstadoPermisoGps.permitido) {
                showEcoSnackBar(
                  messenger,
                  'Sin acceso a tu ubicación: activa el GPS y el permiso.',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Aviso de que el administrador canceló la ruta del chofer, con su motivo.
class AvisoRutaCancelada extends ConsumerWidget {
  const AvisoRutaCancelada({super.key, required this.aviso});

  final RutaCancelada aviso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final motivo = aviso.motivo;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.cancel_rounded, color: scheme.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Tu ruta fue cancelada',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              motivo == null || motivo.isEmpty
                  ? 'El administrador canceló la ruta. Lo que ya recolectaste '
                        'queda registrado.'
                  : 'Motivo: $motivo\nLo que ya recolectaste queda registrado.',
              style: TextStyle(fontSize: 16, color: scheme.onErrorContainer),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  ref.read(rutaActivaProvider.notifier).confirmarCancelacion(),
              child: const Text('Entendido'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado vacío: el chofer no tiene ruta asignada hoy.
class SinRutaAsignada extends ConsumerWidget {
  const SinRutaAsignada({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puntos = _puntosVisiblesChofer(
      ref.watch(puntosChoferProvider).value ?? const <PuntoReciclaje>[],
    );
    final scheme = Theme.of(context).colorScheme;
    final cancelada = ref.watch(
      rutaActivaProvider.select(
        (AsyncValue<JornadaChofer> j) => j.value?.cancelada,
      ),
    );
    return Column(
      children: <Widget>[
        if (cancelada != null) ...<Widget>[
          AvisoRutaCancelada(aviso: cancelada),
          const SizedBox(height: 16),
        ],
        const EcoHeroBanner(
          icon: Icons.event_available_rounded,
          title: 'No tienes rutas asignadas por el momento',
          subtitle:
              'Cuando el administrador genere tu ruta aparecerá aquí '
              'automáticamente con sus paradas y recorrido.',
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () {
                ref.invalidate(rutaActivaProvider);
                ref.invalidate(puntosChoferProvider);
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Buscar ruta'),
            ),
            FilledButton.tonalIcon(
              onPressed: () => showProponerPuntoDialog(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Proponer nuevo punto'),
            ),
          ],
        ),
        if (puntos.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          EcoCard(
            child: Column(
              children: <Widget>[
                Text(
                  'Puntos de reciclaje activos (${puntos.length})',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Toca un marcador en el mapa para consultar su estado.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                EcoMap(
                  semanticLabel:
                      'Mapa con ${puntos.length} puntos de reciclaje activos',
                  marcadores: <MapaMarcador>[
                    for (final PuntoReciclaje p in puntos)
                      _marcadorPuntoSoloLectura(context, p),
                  ],
                ),
                const SizedBox(height: 12),
                const LeyendaLlenado(paraChofer: true),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Aviso de que se está mostrando la copia local de la ruta.
class AvisoSinConexion extends ConsumerWidget {
  const AvisoSinConexion({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = context.eco;
    return Card(
      color: eco.pendienteContenedor,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
        child: Row(
          children: <Widget>[
            Icon(Icons.cloud_off_rounded, color: eco.onPendienteContenedor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sin conexión: se muestra la ruta guardada en el teléfono.',
                style: TextStyle(
                  color: eco.onPendienteContenedor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Reintentar conexión',
              color: eco.onPendienteContenedor,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => ref.invalidate(rutaActivaProvider),
            ),
          ],
        ),
      ),
    );
  }
}

/// Solo los contenedores Alto, Lleno y Medio (este último con su nota).
List<PuntoReciclaje> _puntosVisiblesChofer(List<PuntoReciclaje> puntos) => [
  for (final PuntoReciclaje p in puntos)
    if (p.estadoLlenado == EstadoLlenado.alto ||
        p.estadoLlenado == EstadoLlenado.lleno ||
        p.estadoLlenado == EstadoLlenado.medio)
      p,
];

Future<void> _ejecutar(
  BuildContext context,
  Future<void> Function() accion,
  String exito,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final zoom = EcoZoomScope.of(context);
  try {
    await accion();
    showEcoSnackBar(messenger, exito, zoom: zoom);
  } on ApiException catch (e) {
    showEcoSnackBar(messenger, e.message, zoom: zoom);
  }
}

/// Alternativa secundaria: Google Maps con TODAS las paradas pendientes.
Future<void> _abrirGoogleMaps(
  BuildContext context,
  WidgetRef ref,
  RutaActiva ruta,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final zoom = EcoZoomScope.of(context);
  final pendientes = <GeoPunto>[
    for (final Parada p in ruta.paradas)
      if (!p.recolectada) p.ubicacion,
  ];
  if (pendientes.isEmpty) {
    return;
  }
  final ok = await ref.read(abrirEnlaceExternoProvider)(
    googleMapsUriParadas(
      pendientes,
      origen: ref.read(locationBroadcasterProvider)?.posicion,
      fin: ruta.destino?.punto,
    ),
  );
  if (!ok) {
    showEcoSnackBar(messenger, 'No se pudo abrir Google Maps.', zoom: zoom);
  }
}

Future<void> _finalizar(
  BuildContext context,
  WidgetRef ref,
  RutaActiva ruta,
) async {
  final rechazadas = ref
      .read(syncOutboxProvider)
      .fallidas
      .where((PendingCollection f) => f.rutaId == ruta.id)
      .length;
  if (rechazadas > 0) {
    final seguir = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: const Text('Hay recolecciones rechazadas'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            '$rechazadas recolección(es) de esta ruta fueron rechazadas y no '
            'están registradas. Resuélvelas (reintentar o descartar) antes de '
            'finalizar, o confirma que quieres finalizar sin ellas.',
          ),
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Resolverlas'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Finalizar sin ellas'),
          ),
        ],
      ),
    );
    if (seguir != true || !context.mounted) {
      return;
    }
  }
  final pendientes = ruta.paradas.length - ruta.recolectadas;
  final ok = await showEcoDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Finalizar ruta'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Text(
          pendientes == 0
              ? '¿Finalizar la ruta? Todas las paradas están recolectadas.'
              : '¿Finalizar la ruta con $pendientes parada(s) sin recolectar?',
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Finalizar'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    await _ejecutar(context, () async {
      // Vacía los pings GPS pendientes antes de cerrar la ruta en el backend.
      await ref.read(locationBroadcasterProvider.notifier).vaciarCola();
      await ref.read(rutaActivaProvider.notifier).finalizar();
    }, 'Ruta finalizada. El camión vuelve a quedar disponible.');
  }
}

/// Encabezado compacto: fecha, estado, barra de avance y "Parada X de N".
class _EncabezadoRuta extends StatelessWidget {
  const _EncabezadoRuta({required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = ruta.paradas.length;
    final progreso = total == 0 ? 0.0 : ruta.recolectadas / total;
    final actual = total == 0 ? 0 : (ruta.recolectadas + 1).clamp(1, total);
    return EcoCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: <Widget>[
              Text(
                'Ruta del ${fechaCorta(ruta.fechaProgramada)}',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              EcoStatusBadge(
                label: ruta.estado.etiqueta,
                ok:
                    ruta.estado == EstadoRuta.enCurso ||
                    ruta.estado == EstadoRuta.completada,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progreso,
              minHeight: 10,
              backgroundColor: scheme.surfaceContainerHighest,
              semanticsLabel: 'Avance de la ruta',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ruta.estado == EstadoRuta.completada
                ? 'Completaste las $total paradas'
                : 'Parada $actual de $total',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Sección plegable, cerrada por defecto: su contenido no se construye hasta
/// que se abre.
class _SeccionDesplegable extends StatelessWidget {
  const _SeccionDesplegable({
    required this.icono,
    required this.titulo,
    required this.child,
  });

  final IconData icono;
  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          leading: Icon(icono),
          title: Text(
            titulo,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: <Widget>[child],
        ),
      ),
    );
  }
}

class _DetallesRuta extends StatelessWidget {
  const _DetallesRuta({required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context) {
    final km = ruta.distanciaKm?.toStringAsFixed(1).replaceAll('.', ',');
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        if (ruta.camionPatente != null)
          EcoInfoChip(
            icon: Icons.local_shipping_outlined,
            label: 'Camión ${ruta.camionPatente}',
          ),
        if (km != null)
          EcoInfoChip(
            icon: Icons.straighten_rounded,
            label: '$km km recorrido total hasta el destino',
          ),
        if (ruta.duracionMin != null)
          EcoInfoChip(
            icon: Icons.schedule_rounded,
            label: '${ruta.duracionMin} min estimados',
          ),
        Text(textoExtremos(ruta), style: const TextStyle(fontSize: 14)),
        if (ruta.totalPuntosEvaluados > 0)
          EcoInfoChip(
            icon: Icons.savings_outlined,
            label:
                '${ruta.puntosExcluidos} de ${ruta.totalPuntosEvaluados} '
                'puntos excluidos (${ruta.porcentajeExcluidos.toStringAsFixed(0)} %)',
          ),
        Text(
          'La ruta incluye contenedores con llenado Alto y Lleno, y los sin '
          'medición cuyo sector recolecta ese día.',
          style: TextStyle(
            fontSize: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TodasLasParadas extends StatelessWidget {
  const _TodasLasParadas({required this.ruta, this.sinOrden = false});

  final RutaActiva ruta;

  /// La ruta aún no tiene orden de visita calculado.
  final bool sinOrden;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final Parada p in ruta.paradas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  sinOrden ? p.nombre : '${p.orden}. ${p.nombre}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  estadoParadaTexto(p),
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MasAcciones extends ConsumerWidget {
  const _MasAcciones({required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (ruta.siguienteParada != null)
              OutlinedButton.icon(
                onPressed: () => _abrirGoogleMaps(context, ref, ruta),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Abrir en Google Maps'),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => showProponerPuntoDialog(context),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Proponer nuevo punto'),
            ),
            if (ruta.estado == EstadoRuta.enCurso) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _finalizar(context, ref, ruta),
                icon: const Icon(Icons.flag_rounded),
                label: const Text('Finalizar ruta'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SiguienteParadaCard extends StatelessWidget {
  const _SiguienteParadaCard({
    required this.parada,
    required this.puedeRegistrar,
  });

  final Parada parada;
  final bool puedeRegistrar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Siguiente parada',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ParadaCard(parada: parada, puedeRegistrar: puedeRegistrar),
        if (!puedeRegistrar) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            'Inicia la ruta para registrar recolecciones.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Mapa de la ruta con la polilínea planificada, las paradas numeradas y la
/// posición (simulada) del camión.
class _MapaRutaCard extends ConsumerWidget {
  const _MapaRutaCard({required this.ruta});

  final RutaActiva ruta;

  List<GeoPunto> _trazado() {
    final codificada = ruta.encodedPolyline;
    if (codificada != null && codificada.isNotEmpty) {
      try {
        final puntos = lineaSegura(decodePolyline(codificada));
        if (puntos.length >= 2) {
          return puntos;
        }
      } on FormatException {
        // Polilínea inválida: se usan las paradas en orden.
      }
    }
    return lineaSegura(<GeoPunto>[
      for (final Parada p in ruta.paradas) p.ubicacion,
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final gps = ref.watch(locationBroadcasterProvider);
    final puntosChofer = _puntosVisiblesChofer(
      ref.watch(puntosChoferProvider).value ?? const <PuntoReciclaje>[],
    );
    final puntosPorId = <int, PuntoReciclaje>{
      for (final PuntoReciclaje p in puntosChofer) p.id: p,
    };
    final paradaPuntoIds = <int>{
      for (final Parada p in ruta.paradas) p.puntoId,
    };
    final otrosPuntos = puntosChofer
        .where((PuntoReciclaje p) => !paradaPuntoIds.contains(p.id))
        .toList();
    final siguiente = ruta.siguienteParada;
    final trazado = _trazado();
    final posCamion = gps?.posicion;
    Parada? anterior;
    for (final Parada p in ruta.paradas) {
      if (p.recolectada) {
        anterior = p;
      }
    }
    final activa = siguiente == null
        ? const <GeoPunto>[]
        : tramoActivoPlanificado(
            trazado,
            destino: siguiente.ubicacion,
            posicion: posCamion,
            anterior: anterior?.ubicacion,
          );
    return EcoCard(
      child: Column(
        children: <Widget>[
          EcoMap(
            semanticLabel: 'Mapa de la ruta con ${ruta.paradas.length} paradas',
            trazado: trazado,
            capaRuta: CapaRutaNavegacion(
              planificada: trazado,
              activa: activa,
              colorActivo: context.eco.info,
              colorTenue: scheme.onSurfaceVariant,
              colorBorde: scheme.surface,
              animar: !MediaQuery.disableAnimationsOf(context),
            ),
            marcadores: <MapaMarcador>[
              for (final PuntoReciclaje p in otrosPuntos)
                _marcadorPuntoSoloLectura(context, p),
              marcadorPlanta(context),
              if (ruta.destino case ExtremoRuta(
                tipo: 'manual',
                punto: final d?,
              ))
                marcadorExtremo(context, d, destino: true),
            ],
            marcadoresRuta: <Marker>[
              for (final Parada p in ruta.paradas)
                marcadorParadaNavegacion(
                  context,
                  p,
                  p.id == siguiente?.id,
                  onTap: () =>
                      _verDetalleParada(context, p, puntosPorId[p.puntoId]),
                ),
              if (posCamion != null)
                marcadorCamionNavegacion(
                  posCamion,
                  activa.length >= 2 ? rumboGrados(activa[0], activa[1]) : 0,
                  rotado: false,
                ),
            ],
          ),
          const SizedBox(height: 12),
          const LeyendaLlenado(paraChofer: true),
          const SizedBox(height: 16),
          _AccionPrincipalRuta(ruta: ruta),
        ],
      ),
    );
  }

  void _verDetalleParada(
    BuildContext context,
    Parada p,
    PuntoReciclaje? puntoReal,
  ) {
    final estado = p.recolectada ? EstadoLlenado.vacio : p.estadoLlenadoInicial;
    final detalle =
        puntoReal ??
        PuntoReciclaje(
          id: p.puntoId,
          nombre: p.nombre,
          direccion: p.direccion,
          tipoPunto: TipoPunto.calle,
          posicion: p.ubicacion,
          porcentajeLlenado: p.recolectada
              ? 0
              : _porcentajeReferencial(p.estadoLlenadoInicial),
          estadoLlenado: estado,
          origenActualizacion: 'manual',
        );
    showPuntoDetalleDialog(context, punto: detalle, esAdmin: false);
  }
}

/// Única acción principal de la ruta: iniciarla o abrir la navegación.
class _AccionPrincipalRuta extends ConsumerStatefulWidget {
  const _AccionPrincipalRuta({required this.ruta});

  final RutaActiva ruta;

  @override
  ConsumerState<_AccionPrincipalRuta> createState() =>
      _AccionPrincipalRutaState();
}

class _AccionPrincipalRutaState extends ConsumerState<_AccionPrincipalRuta> {
  /// Al iniciar se lee el GPS y el servidor ordena las paradas: puede tardar
  /// unos segundos, y un segundo toque no debe repetir el inicio.
  bool _iniciando = false;

  Future<void> _iniciar() async {
    if (_iniciando) {
      return;
    }
    setState(() => _iniciando = true);
    try {
      await asegurarPermisoNotificaciones(context, ref);
      if (!mounted) {
        return;
      }
      await _ejecutar(
        context,
        ref.read(rutaActivaProvider.notifier).iniciar,
        'Ruta iniciada. ¡Buen viaje!',
      );
    } finally {
      if (mounted) {
        setState(() => _iniciando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ruta = widget.ruta;
    return switch (ruta.estado) {
      EstadoRuta.planificada => FilledButton.icon(
        style: _estiloAccionPrincipal,
        onPressed: _iniciar,
        icon: _iniciando
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              )
            : const Icon(Icons.play_arrow_rounded),
        label: Text(_iniciando ? 'Ordenando paradas…' : 'Iniciar ruta'),
      ),
      EstadoRuta.enCurso =>
        ruta.siguienteParada == null
            ? const SizedBox.shrink()
            : FilledButton.icon(
                style: _estiloAccionPrincipal,
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (BuildContext _) => const NavegacionScreen(),
                  ),
                ),
                icon: const Icon(Icons.navigation_rounded),
                label: const Text('Iniciar navegación'),
              ),
      EstadoRuta.completada => const EcoStatusBadge(
        label: 'Ruta completada',
        ok: true,
      ),
      // Sin recorrido todavía: la vista ofrece activar el GPS.
      EstadoRuta.pendienteUbicacion => const SizedBox.shrink(),
      EstadoRuta.cancelada => const EcoStatusBadge(
        label: 'Ruta cancelada',
        ok: false,
      ),
    };
  }
}

final ButtonStyle _estiloAccionPrincipal = FilledButton.styleFrom(
  minimumSize: const Size(240, 56),
  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
);

int _porcentajeReferencial(EstadoLlenado estado) => switch (estado) {
  EstadoLlenado.vacio => 5,
  EstadoLlenado.bajo => 25,
  EstadoLlenado.medio => 55,
  EstadoLlenado.alto => 80,
  EstadoLlenado.lleno => 95,
};

MapaMarcador _marcadorPuntoSoloLectura(BuildContext context, PuntoReciclaje p) {
  final c = coloresLlenado(context, p.estadoLlenado);
  return MapaMarcador(
    posicion: p.posicion,
    descripcion:
        '${p.nombre}: ${p.estadoLlenado.etiqueta} ${p.porcentajeLlenado} %',
    fondo: c.fondo,
    texto: c.texto,
    borde: c.borde,
    icono: p.tipoPunto == TipoPunto.condominio
        ? Icons.apartment_rounded
        : Icons.delete_outline_rounded,
    onTap: () => showPuntoDetalleDialog(context, punto: p, esAdmin: false),
  );
}

/// Estado de la transmisión GPS real del chofer hacia `POST /api/v1/gps/ping`.
class _TransmisionGpsCard extends ConsumerWidget {
  const _TransmisionGpsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final gps = ref.watch(locationBroadcasterProvider);

    final (
      String titulo,
      String badgeTexto,
      Color badgeFondo,
      Color badgeTextoColor,
      IconData icono,
    ) = switch (gps?.estado) {
      null => (
        'GPS detenido',
        'Detenido',
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.gps_off_rounded,
      ),
      EstadoTransmisionGps.iniciando => (
        'Iniciando transmisión GPS...',
        'Iniciando',
        eco.infoContenedor,
        eco.onInfoContenedor,
        Icons.gps_not_fixed_rounded,
      ),
      EstadoTransmisionGps.activo => (
        'GPS activo (cada ${intervaloGps.inSeconds} s)',
        'GPS activo',
        eco.exitoContenedor,
        eco.onExitoContenedor,
        Icons.satellite_alt_rounded,
      ),
      EstadoTransmisionGps.permisoDenegado => (
        'Permiso de ubicación requerido',
        'Permiso requerido',
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.location_disabled_rounded,
      ),
      EstadoTransmisionGps.servicioDesactivado => (
        'GPS del dispositivo apagado',
        'GPS apagado',
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.location_off_rounded,
      ),
      EstadoTransmisionGps.sinSensor => (
        'Sin sensor GPS disponible',
        'Sin sensor',
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.gps_off_rounded,
      ),
      EstadoTransmisionGps.errorRed => (
        'GPS activo · guardando en cola',
        'En cola',
        eco.pendienteContenedor,
        eco.onPendienteContenedor,
        Icons.cloud_off_rounded,
      ),
    };

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Icon(icono, color: scheme.primary),
              Text(
                titulo,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeFondo,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeTexto,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: badgeTextoColor,
                  ),
                ),
              ),
            ],
          ),
          if (gps == null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'La posición del camión se transmite solo mientras la ruta está '
              'en curso y se detiene automáticamente al finalizar o cerrar sesión.',
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ] else ...<Widget>[
            if (gps.ultimoError != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                gps.ultimoError!,
                style: TextStyle(
                  fontSize: 14,
                  color: gps.estado == EstadoTransmisionGps.sinSensor
                      ? scheme.onSurfaceVariant
                      : scheme.error,
                ),
              ),
            ],
            if (gps.posicion != null || gps.ultimoEnvio != null) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  if (gps.posicion case final GeoPunto pos?)
                    EcoInfoChip(
                      icon: Icons.my_location_rounded,
                      label: coordenada(pos.latitud, pos.longitud),
                    ),
                  EcoInfoChip(
                    icon: Icons.speed_rounded,
                    label: '${gps.velocidadKmh.toStringAsFixed(0)} km/h',
                  ),
                  if (gps.precisionM != null)
                    EcoInfoChip(
                      icon: Icons.gps_fixed_rounded,
                      label: '±${gps.precisionM!.toStringAsFixed(0)} m',
                    ),
                  if (gps.ultimoEnvio != null)
                    EcoInfoChip(
                      icon: Icons.schedule_send_rounded,
                      label:
                          'Último envío ${horaLarga(gps.ultimoEnvio!)} · '
                          '${gps.envios} envíos',
                    ),
                  if (gps.pendientesCola > 0)
                    EcoInfoChip(
                      icon: Icons.upload_rounded,
                      label: '${gps.pendientesCola} en cola',
                    ),
                ],
              ),
            ],
            if (gps.estado == EstadoTransmisionGps.permisoDenegado ||
                gps.estado ==
                    EstadoTransmisionGps.servicioDesactivado) ...<Widget>[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(locationBroadcasterProvider.notifier)
                        .reintentarPermiso(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Reintentar GPS'),
                  ),
                  if (LocationBroadcasterNotifier.puedeAbrirAjustes)
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(locationBroadcasterProvider.notifier)
                          .abrirAjustesGps(),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Abrir ajustes'),
                    ),
                ],
              ),
            ],
            if (gps.pendientesCola > 0) ...<Widget>[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(locationBroadcasterProvider.notifier).vaciarCola(),
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Reintentar envío GPS'),
              ),
            ],
            if (AppConfig.demoMode) ...<Widget>[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref
                    .read(simuladorUbicacionProvider.notifier)
                    .colocarEnPlanta(),
                icon: const Icon(Icons.factory_rounded),
                label: const Text('Ubicar el camión en la Planta'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => ref
                    .read(locationBroadcasterProvider.notifier)
                    .emitirPasoSimuladoDemo(),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Avanzar posición'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
