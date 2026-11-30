import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/colores_chofer.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/widgets/motivo_dialog.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/theme/eco_colors.dart';
import '../../camiones/application/camiones_notifier.dart';
import '../../camiones/domain/camion.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../../choferes/domain/chofer.dart';
import '../../desvios/presentation/calles_problematicas_card.dart';
import '../application/reparto_notifier.dart';
import '../application/ruta_resaltada_notifier.dart';
import '../application/rutas_notifier.dart';
import '../domain/pareja_asignacion.dart';
import '../domain/planta.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'control_cantidad.dart';
import 'mapa_extremos.dart';
import 'mapa_propuesta.dart';
import 'ruta_detalle.dart';
import 'rutas_multiples_screen.dart';
import 'selector_chofer_camion.dart';
import 'selector_criterio.dart';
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

/// Formulario para generar la ruta de un chofer y su camión.
class GeneradorRutaCard extends ConsumerStatefulWidget {
  const GeneradorRutaCard({super.key});

  @override
  ConsumerState<GeneradorRutaCard> createState() => _GeneradorRutaCardState();
}

class _GeneradorRutaCardState extends ConsumerState<GeneradorRutaCard> {
  ModoSeleccion _modo = ModoSeleccion.chofer;
  int? _principalId;
  int? _secundarioId;
  Trayecto _trayecto = const Trayecto();

  /// Puntos pedidos; null son todos los disponibles.
  int? _cantidad;
  Criterio _criterio = Criterio.llenos;

  /// Puntos elegidos a mano; null es la selección automática.
  Set<int>? _manual;
  bool _generando = false;
  String? _error;
  RutaActiva? _generada;

  Future<void> _elegirFecha() async {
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
      setState(() => _generada = null);
    }
  }

  Future<void> _generar(
    ParejaAsignacion pareja,
    List<Camion> camiones,
    List<Chofer> choferes,
    _Seleccion seleccion,
  ) async {
    final camion = camiones.firstWhere((Camion c) => c.id == pareja.camionId);
    final chofer = choferes.firstWhere((Chofer c) => c.id == pareja.choferId);
    setState(() {
      _generando = true;
      _error = null;
      _generada = null;
    });
    try {
      final r = await ref
          .read(rutasProvider.notifier)
          .generar(
            camionId: camion.id,
            camionPatente: camion.patente,
            choferId: chofer.id,
            choferNombre: chofer.nombre,
            trayecto: _trayecto,
            cantidad: seleccion.puntos.length,
            criterio: seleccion.criterio,
            manual: _manual != null,
            puntoIds: <int>[for (final p in seleccion.puntos) p.id],
          );
      ref.read(rutaResaltadaProvider.notifier).resaltar(r.datos.id);
      if (mounted) {
        setState(() {
          _generada = r.datos;
          _generando = false;
          _principalId = null;
          _secundarioId = null;
          _trayecto = const Trayecto();
          _cantidad = null;
          _criterio = Criterio.llenos;
          _manual = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        // Pudieron cambiar los puntos: se actualiza lo disponible.
        ref.invalidate(puntosParaRepartirProvider);
        setState(() {
          _error = e.message;
          _generando = false;
        });
      }
    }
  }

  /// Los puntos que llevaría la ruta con lo elegido en el formulario.
  _Seleccion _seleccionar(PuntosParaRepartir? datos, int? choferId) {
    final puntos = datos?.puntos ?? const <PuntoPropuesto>[];
    final total = puntos.length;
    final referencia = choferId == null
        ? _trayecto.origen
        : datos?.referencia(choferId, _trayecto.origen);
    final criterio = referencia == null ? Criterio.llenos : _criterio;
    final origen =
        _trayecto.origen ?? (datos?.origenesGps ?? const {})[choferId];
    final List<PuntoPropuesto> elegidos;
    if (_manual case final Set<int> manual) {
      elegidos = <PuntoPropuesto>[
        for (final p in puntos)
          if (manual.contains(p.id)) p,
      ];
    } else {
      final cantidad = (_cantidad ?? total) > total
          ? total
          : _cantidad ?? total;
      elegidos =
          (criterio == Criterio.cercanos
                  ? porCercania(puntos, referencia!)
                  : porPrioridad(puntos))
              .take(cantidad)
              .toList();
    }
    return _Seleccion(
      puntos: ordenarVisita(elegidos, origen ?? plantaTerranova),
      criterio: criterio,
      origen: origen,
    );
  }

  /// Agrega o quita un punto tocado en el mapa.
  void _alternarPunto(PuntoPropuesto punto, List<PuntoPropuesto> actuales) {
    final ids = <int>{for (final p in actuales) p.id};
    if (!ids.remove(punto.id)) {
      ids.add(punto.id);
    }
    setState(() {
      _manual = ids;
      _generada = null;
    });
  }

  Widget _puntosDeLaRuta(
    AsyncValue<PuntosParaRepartir> disponibles,
    _Seleccion seleccion,
    int? choferId,
    String dia,
  ) {
    if (disponibles.error case final Object e when !disponibles.isLoading) {
      return ErrorRetry(
        message: e is ApiException ? e.message : 'No se pudo cargar.',
        onRetry: () => ref.invalidate(puntosParaRepartirProvider(dia)),
      );
    }
    final datos = disponibles.value;
    if (datos == null) {
      return const LinearProgressIndicator(
        semanticsLabel: 'Cargando puntos disponibles',
      );
    }
    final total = datos.puntos.length;
    final llenos = datos.puntos.where((p) => p.lleno).length;
    final cantidad = seleccion.puntos.length;
    final entranLlenos = seleccion.puntos.where((p) => p.lleno).length;
    final manual = _manual != null;
    final sinReferencia =
        choferId != null &&
        datos.referencia(choferId, _trayecto.origen) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: <Widget>[
        const Text(
          'Puntos para esta ruta',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        ControlCantidad(
          etiqueta: 'Cantidad',
          valor: cantidad,
          maximo: total,
          onCambio: (int n) => setState(() {
            _cantidad = n;
            _manual = null;
          }),
        ),
        SelectorCriterio(
          valor: seleccion.criterio,
          personalizada: manual,
          permiteCercanos:
              !sinReferencia && (choferId != null || _trayecto.origen != null),
          aviso: choferId == null && _trayecto.origen == null
              ? 'Elige un chofer para usar la cercanía.'
              : datos.avisoReferencia(
                  choferId,
                  _trayecto.origen,
                  _criterio,
                  DateTime.now(),
                ),
          onCambio: (Criterio c) => setState(() {
            _criterio = c;
            _manual = null;
          }),
        ),
        if (manual)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _manual = null),
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Volver a selección automática'),
            ),
          ),
        if (total == 0)
          const Text('No hay puntos Alto ni Lleno disponibles para esta fecha.')
        else ...<Widget>[
          Text(
            '$cantidad de $total puntos disponibles ($llenos Lleno, '
            '${total - llenos} Alto)',
          ),
          Text('Entran $entranLlenos Lleno y ${cantidad - entranLlenos} Alto.'),
          const Text(ayudaCantidad, style: TextStyle(fontSize: 14)),
        ],
      ],
    );
  }

  /// Mapa y resumen de la propuesta; con chofer y camión pide el recorrido
  /// por calles.
  Widget _vistaPrevia(
    PuntosParaRepartir datos,
    _Seleccion seleccion,
    ParejaAsignacion pareja,
    String dia,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final calles = ref.watch(vistaRutaProvider(dia));
    final choferId = pareja.choferId;
    final origen = seleccion.origen;
    final ids = <int>[for (final p in seleccion.puntos) p.id]..sort();
    final clave = pareja.completa && origen != null && ids.isNotEmpty
        ? '$choferId:${pareja.camionId}:${_trayecto.clave}:'
              '${origen.latitud},${origen.longitud}:${ids.join(',')}'
        : null;
    ref.read(vistaRutaProvider(dia).notifier).pedir(clave, <String, Object?>{
      'chofer_id': choferId,
      'camion_id': pareja.camionId,
      'manual': true,
      'punto_ids': <int>[for (final p in seleccion.puntos) p.id],
      ..._trayecto.toJson(),
    });
    final estimacion =
        calles[clave] ??
        (choferId != null && origen == null
            ? const EstimacionRuta(km: 0, minutos: 0, pendiente: true)
            : EstimacionRuta.local(
                seleccion.puntos,
                origen: origen ?? plantaTerranova,
                destino: _trayecto.destino ?? plantaTerranova,
              ));
    final porId = <int, PuntoPropuesto>{
      for (final p in seleccion.puntos) p.id: p,
    };
    final paradas = estimacion.puntoIds == null
        ? seleccion.puntos
        : <PuntoPropuesto>[for (final id in estimacion.puntoIds!) ?porId[id]];
    final camion = pareja.camionId == null
        ? null
        : ref.watch(ultimasPosicionesProvider).value?[pareja.camionId];
    final llenos = paradas.where((p) => p.lleno).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: <Widget>[
        const Text('Toca un punto del mapa para agregarlo o quitarlo.'),
        MapaPropuesta(
          semanticLabel: 'Vista previa de la ruta',
          claveEncuadre: '$choferId:${_trayecto.clave}',
          origenGeneral: _trayecto.origen,
          destinoGeneral: _trayecto.destino,
          rutas: <RutaEnMapa>[
            RutaEnMapa(
              nombre: 'Parada de la ruta',
              color: colorDeChofer(0),
              puntos: paradas,
              estimacion: estimacion,
              origen: origen,
              destino: _trayecto.destino,
            ),
          ],
          sinAsignar: <PuntoPropuesto>[
            for (final p in datos.puntos)
              if (!porId.containsKey(p.id)) p,
          ],
          noDisponibles: datos.noDisponibles,
          referencias: <CamionDeReferencia>[
            if (camion?.posicion case final GeoPunto posicion)
              CamionDeReferencia(
                nombre: 'camión ${camion!.patente}',
                posicion: posicion,
                color: colorDeChofer(0),
              ),
          ],
          accion: 'Toca para agregarlo o quitarlo',
          onPunto: (PuntoPropuesto p) => _alternarPunto(p, seleccion.puntos),
        ),
        LeyendaPropuesta(
          rutas: <(Widget, String)>[
            (
              NumeroEnColor(texto: '1', color: colorDeChofer(0)),
              'En la ruta, en orden de visita',
            ),
          ],
          sinAsignar: 'Disponibles (${datos.puntos.length - paradas.length})',
          hayReferencias: camion != null,
          hayNoDisponibles: datos.noDisponibles.isNotEmpty,
        ),
        Text(
          '${paradas.length} puntos ($llenos Lleno, '
          '${paradas.length - llenos} Alto) · '
          '${choferId == null && origen == null ? 'Elige un chofer para estimar el recorrido' : medidasDeRuta(estimacion)}',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fecha = ref.watch(filtroRutasProvider).fecha;
    final camionesAsync = ref.watch(camionesProvider);
    final choferesAsync = ref.watch(choferesProvider);
    final camiones = camionesAsync.value ?? const <Camion>[];
    final choferes = choferesAsync.value ?? const <Chofer>[];
    final pareja = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: _modo,
      principalId: _principalId,
      secundarioId: _secundarioId,
    );
    final errorCarga = camionesAsync.error ?? choferesAsync.error;
    final dia = fechaApi(fecha);
    final disponibles = ref.watch(puntosParaRepartirProvider(dia));
    final datos = disponibles.value;
    final seleccion = _seleccionar(datos, pareja.choferId);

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
            onPressed: _elegirFecha,
            icon: const Icon(Icons.event_rounded),
            label: Text('Fecha de la ruta nueva: ${_fechaVisible(fecha)}'),
          ),
          const SizedBox(height: 12),
          if (errorCarga != null)
            Text(
              errorCarga is ApiException
                  ? errorCarga.message
                  : 'No se pudieron cargar camiones y choferes.',
              style: TextStyle(color: scheme.error),
            )
          else if (camionesAsync.isLoading || choferesAsync.isLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            )
          else
            SelectorChoferCamion(
              modo: _modo,
              pareja: pareja,
              onModo: (ModoSeleccion m) => setState(() {
                _modo = m;
                _principalId = null;
                _secundarioId = null;
              }),
              onChofer: (int? v) => setState(() {
                if (_modo == ModoSeleccion.chofer) {
                  _principalId = v;
                  _secundarioId = null;
                } else {
                  _secundarioId = v;
                }
              }),
              onCamion: (int? v) => setState(() {
                if (_modo == ModoSeleccion.camion) {
                  _principalId = v;
                  _secundarioId = null;
                } else {
                  _secundarioId = v;
                }
              }),
            ),
          const SizedBox(height: 12),
          SelectorTrayecto(
            valor: _trayecto,
            onCambio: (Trayecto t) => setState(() => _trayecto = t),
          ),
          const SizedBox(height: 16),
          _puntosDeLaRuta(disponibles, seleccion, pareja.choferId, dia),
          if (datos != null) ...<Widget>[
            const SizedBox(height: 12),
            _vistaPrevia(datos, seleccion, pareja, dia),
          ],
          const SizedBox(height: 16),
          if (_generando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: CircularProgressIndicator(),
            )
          else
            FilledButton.icon(
              onPressed: pareja.completa && seleccion.puntos.isNotEmpty
                  ? () => _generar(pareja, camiones, choferes, seleccion)
                  : null,
              icon: const Icon(Icons.alt_route_rounded),
              label: const Text('Generar ruta'),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final creadas = await Navigator.of(context).push<int>(
                MaterialPageRoute<int>(
                  builder: (_) => RutasMultiplesScreen(fecha: fecha),
                ),
              );
              if (creadas != null) {
                showEcoSnackBar(messenger, 'Se crearon $creadas ruta(s).');
              }
            },
            icon: const Icon(Icons.groups_rounded),
            label: const Text('Generar rutas para varios choferes'),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          if (_generada case final RutaActiva r?) ...<Widget>[
            const SizedBox(height: 16),
            _AvisoRutaGenerada(ruta: r),
          ],
        ],
      ),
    );
  }
}

/// Puntos que llevaría la ruta, el criterio aplicado y desde dónde parte.
class _Seleccion {
  const _Seleccion({required this.puntos, required this.criterio, this.origen});

  final List<PuntoPropuesto> puntos;
  final Criterio criterio;

  /// Null mientras no se conozca el GPS del chofer.
  final GeoPunto? origen;
}

/// Aviso de éxito (sin mapa): la ruta nueva aparece resaltada en el listado.
class _AvisoRutaGenerada extends StatelessWidget {
  const _AvisoRutaGenerada({required this.ruta});

  final RutaActiva ruta;

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final distancia = ruta.distanciaKm == null
        ? ''
        : ' · ${ruta.distanciaKm!.toStringAsFixed(1)} km';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: eco.exitoContenedor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle_rounded, color: eco.onExitoContenedor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ruta.estado == EstadoRuta.pendienteUbicacion
                  ? 'Ruta #${ruta.id} pendiente de ubicación: sus '
                        '${ruta.totalParadas} puntos quedan reservados y se '
                        'calculará cuando el chofer active su GPS.'
                  : 'Ruta #${ruta.id} generada con ${ruta.totalParadas} paradas'
                        '$distancia. Está en la lista de abajo; usa "Ver '
                        'detalle" para ver el mapa.',
              style: TextStyle(
                color: eco.onExitoContenedor,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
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
