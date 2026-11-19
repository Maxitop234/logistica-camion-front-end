import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../camiones/application/camiones_notifier.dart';
import '../../camiones/domain/camion.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../../choferes/domain/chofer.dart';
import '../application/rutas_notifier.dart';
import '../data/rutas_repository.dart';
import '../domain/planta.dart';
import '../domain/ruta_activa.dart';
import 'ruta_detalle.dart';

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
      ],
    );
  }
}

String _fechaVisible(DateTime f) => fechaCorta(fechaApi(f));

/// Formulario para generar la ruta de un camión y su chofer.
class GeneradorRutaCard extends ConsumerStatefulWidget {
  const GeneradorRutaCard({super.key});

  @override
  ConsumerState<GeneradorRutaCard> createState() => _GeneradorRutaCardState();
}

class _GeneradorRutaCardState extends ConsumerState<GeneradorRutaCard> {
  int? _camionId;
  int? _choferId;
  bool _generando = false;
  String? _error;
  ConOrigen<RutaActiva>? _resultado;

  Future<void> _elegirFecha() async {
    final actual = ref.read(filtroRutasProvider).fecha;
    final hoy = DateTime.now();
    final elegida = await showEcoDatePicker(
      context: context,
      initialDate: actual,
      firstDate: DateTime(hoy.year - 1),
      lastDate: DateTime(hoy.year + 1, 12, 31),
    );
    if (elegida != null) {
      ref.read(filtroRutasProvider.notifier).fecha(elegida);
      setState(() => _resultado = null);
    }
  }

  Future<void> _generar(List<Camion> camiones, List<Chofer> choferes) async {
    final camion = camiones.firstWhere((Camion c) => c.id == _camionId);
    final chofer = choferes.firstWhere((Chofer c) => c.id == _choferId);
    setState(() {
      _generando = true;
      _error = null;
    });
    try {
      final r = await ref
          .read(rutasProvider.notifier)
          .generar(
            camionId: camion.id,
            camionPatente: camion.patente,
            choferId: chofer.id,
            choferNombre: chofer.nombre,
          );
      if (mounted) {
        setState(() {
          _resultado = r;
          _generando = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _generando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fecha = ref.watch(filtroRutasProvider).fecha;
    final camionesAsync = ref.watch(camionesProvider);
    final choferesAsync = ref.watch(choferesProvider);

    final camiones = <Camion>[
      for (final Camion c in camionesAsync.value ?? const <Camion>[])
        if (c.estadoOperativo == 'disponible') c,
    ];
    final choferes = <Chofer>[
      for (final Chofer c in choferesAsync.value ?? const <Chofer>[])
        if (c.isActive && c.disponible) c,
    ];
    final camionId = camiones.any((Camion c) => c.id == _camionId)
        ? _camionId
        : null;
    final choferId = choferes.any((Chofer c) => c.id == _choferId)
        ? _choferId
        : null;
    final errorCarga = camionesAsync.error ?? choferesAsync.error;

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
            'Sale y vuelve a la $plantaTerranovaNombre. Solo se incluyen '
            'puntos con llenado Alto y Lleno; el orden y recorrido por calles '
            'se optimizan con OpenStreetMap (OSRM).',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _elegirFecha,
            icon: const Icon(Icons.event_rounded),
            label: Text('Fecha: ${_fechaVisible(fecha)}'),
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
          else ...<Widget>[
            EcoSelectField<int?>(
              label: 'Camión disponible',
              value: camionId,
              options: <int?, String>{
                null: camiones.isEmpty
                    ? 'No hay camiones disponibles'
                    : 'Selecciona un camión',
                for (final Camion c in camiones)
                  c.id: '${c.patente} · ${c.marca} ${c.modelo}',
              },
              onChanged: (int? v) => setState(() {
                _camionId = v;
                // Propone al chofer asignado al camión, si está disponible.
                final propio = camiones
                    .where((Camion c) => c.id == v)
                    .firstOrNull
                    ?.choferId;
                if (propio != null &&
                    choferes.any((Chofer c) => c.id == propio)) {
                  _choferId = propio;
                }
              }),
            ),
            const SizedBox(height: 12),
            EcoSelectField<int?>(
              label: 'Chofer',
              value: choferId,
              options: <int?, String>{
                null: choferes.isEmpty
                    ? 'No hay choferes disponibles'
                    : 'Selecciona un chofer',
                for (final Chofer c in choferes) c.id: c.nombre,
              },
              onChanged: (int? v) => setState(() => _choferId = v),
            ),
          ],
          const SizedBox(height: 16),
          if (_generando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: CircularProgressIndicator(),
            )
          else
            FilledButton.icon(
              onPressed: camionId == null || choferId == null
                  ? null
                  : () => _generar(camiones, choferes),
              icon: const Icon(Icons.alt_route_rounded),
              label: const Text('Generar ruta'),
            ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          if (_resultado case final ConOrigen<RutaActiva> r?) ...<Widget>[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Ruta #${r.datos.id} generada',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar vista previa',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _resultado = null),
                ),
              ],
            ),
            RutaDetalle(ruta: r.datos),
          ],
        ],
      ),
    );
  }
}

/// Rutas de la fecha elegida, con filtro por estado.
class ListadoRutas extends ConsumerWidget {
  const ListadoRutas({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroRutasProvider);
    final rutas = ref.watch(rutasProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Rutas del ${_fechaVisible(filtro.fecha)}',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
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
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => ErrorRetry(
            message: e is ApiException ? e.message : 'No se pudo cargar.',
            onRetry: () => ref.invalidate(rutasProvider),
          ),
          data: (ConOrigen<List<RutaActiva>> r) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (r.datos.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No hay rutas para esta fecha.'),
                )
              else
                for (final RutaActiva ruta in r.datos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _RutaResumenCard(ruta: ruta),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RutaResumenCard extends StatelessWidget {
  const _RutaResumenCard({required this.ruta});

  final RutaActiva ruta;

  void _verDetalle(BuildContext context) {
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

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = ruta.totalParadas;
    return EcoCard(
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
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _verDetalle(context),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Ver detalle'),
          ),
        ],
      ),
    );
  }
}
