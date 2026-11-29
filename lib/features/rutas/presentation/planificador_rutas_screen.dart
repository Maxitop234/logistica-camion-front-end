import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/colores_chofer.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_chofer_avatar.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../camiones/application/camiones_notifier.dart';
import '../../camiones/domain/camion.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../../choferes/domain/chofer.dart';
import '../../flota/data/flota_repository.dart';
import '../../flota/domain/flota_en_vivo.dart';
import '../../navegacion/domain/geo.dart';
import '../application/reparto_notifier.dart';
import '../domain/planta.dart';
import '../domain/polyline.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'mapa_extremos.dart';

/// Última posición conocida de cada camión, solo como referencia visual
/// mientras un chofer sin GPS reciente tiene el recorrido pendiente.
final _ultimasPosicionesProvider =
    FutureProvider.autoDispose<Map<int, CamionEnMapa>>((ref) async {
      try {
        final flota = await ref.watch(flotaRepositoryProvider).listarFlota();
        return <int, CamionEnMapa>{
          for (final c in flota)
            if (c.posicion != null) c.id: c,
        };
      } on ApiException {
        return const <int, CamionEnMapa>{};
      }
    });

/// Planificador de rutas para uno o varios choferes: los puntos Alto y Lleno
/// se seleccionan y reparten al instante, la propuesta se puede ajustar y recién
/// entonces se crea. Al cerrar devuelve los ids de las rutas creadas.
class PlanificadorRutasScreen extends ConsumerStatefulWidget {
  const PlanificadorRutasScreen({super.key, required this.fecha});

  final DateTime fecha;

  @override
  ConsumerState<PlanificadorRutasScreen> createState() =>
      _PlanificadorRutasScreenState();
}

class _PlanificadorRutasScreenState
    extends ConsumerState<PlanificadorRutasScreen> {
  final _cantidad = TextEditingController();
  final _focoCantidad = FocusNode();
  final _busqueda = TextEditingController();
  String? _sector;
  bool _creando = false;
  String? _error;
  ElegirPor _elegirPor = ElegirPor.chofer;

  /// Choferes con la lista de paradas desplegada (todas cerradas al abrir).
  final Set<int> _abiertos = <int>{};

  late final String _fecha = fechaApi(widget.fecha);

  @override
  void dispose() {
    _cantidad.dispose();
    _focoCantidad.dispose();
    _busqueda.dispose();
    super.dispose();
  }

  RepartoNotifier get _notifier => ref.read(repartoProvider(_fecha).notifier);

  Future<void> _confirmar(EstadoReparto estado) async {
    final aceptado = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('Crear ${estado.elegidos.length} ruta(s)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: <Widget>[
              Text('Fecha: $_fecha'),
              for (final ChoferElegido e in estado.elegidos)
                Text(
                  estado.esperaSeleccion(e.choferId)
                      ? '${e.nombre} (${e.patente}): pendiente de ubicación; '
                            'hasta ${estado.cantidadDe(e.choferId)} puntos '
                            '(${estado.criterio.etiqueta.toLowerCase()}) al '
                            'activar el GPS'
                      : '${e.nombre} (${e.patente}): '
                            '${estado.de(e.choferId).length} puntos, '
                            '${_medidas(estado.estimacion(e.choferId))}, '
                            '${_extremos(estado.trayecto(e.choferId))}',
                ),
              Text('Quedan ${estado.sinAsignar.length} puntos sin asignar.'),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Crear rutas'),
          ),
        ],
      ),
    );
    if (aceptado != true || !mounted) {
      return;
    }
    setState(() {
      _creando = true;
      _error = null;
    });
    try {
      final creadas = await _notifier.confirmar();
      if (mounted) {
        Navigator.of(context).pop(creadas);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _creando = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final puntos = ref.watch(puntosParaRepartirProvider(_fecha));
    final choferes = ref.watch(choferesProvider);
    final camiones = ref.watch(camionesProvider);
    final estado = ref.watch(repartoProvider(_fecha));
    final error = puntos.error ?? choferes.error ?? camiones.error;
    final datos = puntos.value;

    return Scaffold(
      appBar: AppBar(title: Text('Planificador · $_fecha')),
      body: SafeArea(
        child: error != null && !puntos.isLoading
            ? Center(
                child: ErrorRetry(
                  message: error is ApiException
                      ? error.message
                      : mensajeErrorGeneral,
                  onRetry: () => ref
                    ..invalidate(puntosParaRepartirProvider(_fecha))
                    ..invalidate(choferesProvider)
                    ..invalidate(camionesProvider),
                ),
              )
            : datos == null || !choferes.hasValue || !camiones.hasValue
            ? const Center(child: CircularProgressIndicator())
            : _contenido(datos, choferes.value!, camiones.value!, estado),
      ),
    );
  }

  Widget _contenido(
    PuntosParaRepartir datos,
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final ancho = isWideLayout(context, constraints.maxWidth);
        final ultimas =
            estado.elegidos.any((e) => estado.estimacion(e.choferId).pendiente)
            ? ref.watch(_ultimasPosicionesProvider).value ??
                  const <int, CamionEnMapa>{}
            : const <int, CamionEnMapa>{};
        final referencias = <ChoferElegido, CamionEnMapa>{
          for (final e in estado.elegidos)
            if (estado.estimacion(e.choferId).pendiente)
              if (ultimas[e.camionId] case final CamionEnMapa c) e: c,
        };
        final lista = <Widget>[
          _seleccion(datos, estado),
          ..._listaChoferes(choferes, camiones, estado, referencias),
          if (estado.sinAsignar.isNotEmpty) _sinAsignar(estado),
        ];
        final pie = _pie(choferes, camiones, estado);
        final leyenda = _leyenda(estado, referencias);
        if (ancho) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _resumen(datos, estado, constraints.maxHeight),
                    const Divider(height: 9),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: lista,
                      ),
                    ),
                    pie,
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: <Widget>[
                      leyenda,
                      Expanded(
                        child: _mapa(estado, referencias, expandir: true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _resumen(datos, estado, constraints.maxHeight),
            const Divider(height: 9),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: <Widget>[
                  _mapa(estado, referencias, expandir: false),
                  const SizedBox(height: 8),
                  leyenda,
                  const SizedBox(height: 12),
                  ...lista,
                ],
              ),
            ),
            pie,
          ],
        );
      },
    );
  }

  Widget _resumen(PuntosParaRepartir datos, EstadoReparto estado, double alto) {
    final scheme = Theme.of(context).colorScheme;
    Widget cifra(String titulo, String valor, {Widget? marca}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: <Widget>[
          ?marca,
          Flexible(
            child: Text.rich(
              TextSpan(
                text: '$titulo: ',
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
                children: <InlineSpan>[
                  TextSpan(
                    text: valor,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final llenos = datos.puntos.where((p) => p.lleno).length;
    final seleccionados = estado.modo == ModoPuntos.manual
        ? estado.marcados.length
        : estado.asignados.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alto * 0.24),
        child: SingleChildScrollView(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              cifra(
                'Alto y Lleno',
                '${datos.puntos.length} '
                    '(${datos.puntos.length - llenos} Alto, $llenos Lleno)',
              ),
              cifra('Seleccionados', '$seleccionados'),
              cifra('Sin asignar', '${estado.sinAsignar.length}'),
              cifra('En otra ruta', '${datos.enOtraRuta}'),
              for (final ChoferElegido e in estado.elegidos)
                cifra(
                  e.nombre,
                  estado.esperaSeleccion(e.choferId)
                      ? 'al activar el GPS'
                      : '${estado.de(e.choferId).length}',
                  marca: _numero(e.color),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Modo de selección y sus opciones.
  Widget _seleccion(PuntosParaRepartir datos, EstadoReparto estado) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: <Widget>[
          const Text(
            'Selección de puntos',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          SegmentedButton<ModoPuntos>(
            showSelectedIcon: false,
            segments: const <ButtonSegment<ModoPuntos>>[
              ButtonSegment<ModoPuntos>(
                value: ModoPuntos.automatico,
                label: Text('Automática'),
              ),
              ButtonSegment<ModoPuntos>(
                value: ModoPuntos.manual,
                label: Text('Manual'),
              ),
            ],
            selected: <ModoPuntos>{estado.modo},
            onSelectionChanged: (Set<ModoPuntos> v) => _notifier.modo(v.first),
          ),
          if (estado.modo == ModoPuntos.automatico)
            ..._automatica(estado)
          else
            ..._manual(datos, estado),
        ],
      ),
    ),
  );

  List<Widget> _automatica(EstadoReparto estado) {
    final valor = estado.cantidadGeneral;
    if (!_focoCantidad.hasFocus && _cantidad.text != '$valor') {
      _cantidad.text = '$valor';
    }
    final maximo = estado.maximo;
    return <Widget>[
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final Criterio c in Criterio.values)
            ChoiceChip(
              label: Text(c.etiqueta),
              selected: estado.criterio == c,
              onSelected: (_) => _notifier.criterio(c),
            ),
        ],
      ),
      TextField(
        controller: _cantidad,
        focusNode: _focoCantidad,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onChanged: (String v) {
          final n = int.tryParse(v);
          _notifier.cantidad(n == null || n < 1 ? null : n);
        },
        decoration: InputDecoration(
          labelText: 'Puntos por chofer',
          errorMaxLines: 3,
          errorText: valor > maximo
              ? 'El máximo por ruta es $maximo: se usarán $maximo.'
              : null,
        ),
      ),
      Slider(
        value: valor.clamp(1, maximo).toDouble(),
        min: 1,
        max: maximo.toDouble(),
        label: '$valor',
        semanticFormatterCallback: (double v) => '${v.round()} puntos',
        onChanged: (double v) {
          _focoCantidad.unfocus();
          _notifier.cantidad(v.round());
        },
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Priorizar Lleno'),
        value: estado.priorizarLleno,
        onChanged: _notifier.priorizarLleno,
      ),
    ];
  }

  List<Widget> _manual(PuntosParaRepartir datos, EstadoReparto estado) {
    final texto = _busqueda.text.trim().toLowerCase();
    final sectores = <String>{
      for (final p in datos.puntos)
        if (p.sector.isNotEmpty) p.sector,
    }.toList()..sort();
    final sector = sectores.contains(_sector) ? _sector : null;
    final visibles = <PuntoPropuesto>[
      for (final p in datos.puntos)
        if ((sector == null || p.sector == sector) &&
            p.nombre.toLowerCase().contains(texto))
          p,
    ];
    return <Widget>[
      const Text(
        'Marca los puntos en la lista o en el mapa; se reparten entre los '
        'choferes elegidos.',
      ),
      TextField(
        controller: _busqueda,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Buscar punto',
          prefixIcon: Icon(Icons.search_rounded),
        ),
      ),
      if (sectores.isNotEmpty)
        DropdownButton<String?>(
          isExpanded: true,
          value: sector,
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(child: Text('Todos los sectores')),
            for (final String s in sectores)
              DropdownMenuItem<String?>(value: s, child: Text(s)),
          ],
          onChanged: (String? v) => setState(() => _sector = v),
        ),
      Wrap(
        spacing: 8,
        children: <Widget>[
          TextButton.icon(
            onPressed: visibles.isEmpty
                ? null
                : () => _notifier.marcar(<int>[
                    for (final p in visibles) p.id,
                  ], marcado: true),
            icon: const Icon(Icons.done_all_rounded),
            label: const Text('Seleccionar todos'),
          ),
          TextButton.icon(
            onPressed: estado.marcados.isEmpty ? null : _notifier.limpiar,
            icon: const Icon(Icons.remove_done_rounded),
            label: const Text('Limpiar'),
          ),
        ],
      ),
      if (visibles.isEmpty)
        const Text('No hay puntos con ese filtro.')
      else
        SizedBox(
          height: math.min(visibles.length * 64, 320).toDouble(),
          child: ListView.builder(
            itemCount: visibles.length,
            itemBuilder: (BuildContext ctx, int i) {
              final p = visibles[i];
              return CheckboxListTile(
                key: ValueKey<int>(p.id),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                value: estado.marcados.contains(p.id),
                title: Text(p.nombre, style: const TextStyle(fontSize: 14)),
                subtitle: Text(
                  '${p.lleno ? 'Lleno' : 'Alto'} · ${p.porcentaje} %'
                  '${p.sector.isEmpty ? '' : ' · ${p.sector}'}',
                  style: const TextStyle(fontSize: 14),
                ),
                onChanged: (bool? v) =>
                    _notifier.marcar(<int>[p.id], marcado: v ?? false),
              );
            },
          ),
        ),
    ];
  }

  Widget _paraTodos(EstadoReparto estado) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: <Widget>[
          const Text(
            'Para todos',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          SelectorTrayecto(valor: estado.general, onCambio: _notifier.general),
        ],
      ),
    ),
  );

  /// Una fila por chofer o por camión; quien no tiene pareja fija toma una
  /// libre, que se puede cambiar.
  List<_Fila> _filas(
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
  ) {
    final camionesUsados = <int>{for (final e in estado.elegidos) e.camionId};
    final choferesUsados = <int>{for (final e in estado.elegidos) e.choferId};
    if (_elegirPor == ElegirPor.chofer) {
      return <_Fila>[
        for (final Chofer c in choferes)
          () {
            final elegido = estado.elegidos
                .where((e) => e.choferId == c.id)
                .firstOrNull;
            final libres = c.camionId == null
                ? <Camion>[
                    for (final m in camiones)
                      if (camionLibre(m) && !camionesUsados.contains(m.id)) m,
                  ]
                : const <Camion>[];
            final camion =
                camiones
                    .where((m) => m.id == (c.camionId ?? elegido?.camionId))
                    .firstOrNull ??
                libres.firstOrNull;
            return _Fila(
              chofer: c,
              camion: camion,
              elegido: elegido,
              camionesLibres: libres,
              motivo:
                  motivoNoElegible(c, camiones) ??
                  (camion == null ? 'No quedan camiones libres' : null),
            );
          }(),
      ];
    }
    return <_Fila>[
      for (final Camion m in camiones)
        () {
          final elegido = estado.elegidos
              .where((e) => e.camionId == m.id)
              .firstOrNull;
          final libres = m.choferId == null
              ? <Chofer>[
                  for (final c in choferes)
                    if (choferLibre(c) && !choferesUsados.contains(c.id)) c,
                ]
              : const <Chofer>[];
          final chofer =
              choferes
                  .where((c) => c.id == (m.choferId ?? elegido?.choferId))
                  .firstOrNull ??
              libres.firstOrNull;
          return _Fila(
            chofer: chofer,
            camion: m,
            elegido: elegido,
            choferesLibres: libres,
            motivo:
                motivoCamionNoElegible(m, choferes, camiones) ??
                (chofer == null ? 'Sin chofer asignado' : null),
          );
        }(),
    ];
  }

  List<Widget> _listaChoferes(
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
    Map<ChoferElegido, CamionEnMapa> referencias,
  ) {
    final porChofer = _elegirPor == ElegirPor.chofer;
    final filas = _filas(choferes, camiones, estado);
    final ordenadas = <_Fila>[
      ...filas.where((f) => f.motivo == null),
      ...filas.where((f) => f.motivo != null),
    ];

    return <Widget>[
      SegmentedButton<ElegirPor>(
        showSelectedIcon: false,
        segments: const <ButtonSegment<ElegirPor>>[
          ButtonSegment<ElegirPor>(
            value: ElegirPor.chofer,
            icon: Icon(Icons.badge_outlined),
            label: Text('Elegir por chofer'),
          ),
          ButtonSegment<ElegirPor>(
            value: ElegirPor.camion,
            icon: Icon(Icons.local_shipping_outlined),
            label: Text('Elegir por camión'),
          ),
        ],
        selected: <ElegirPor>{_elegirPor},
        onSelectionChanged: (Set<ElegirPor> s) =>
            setState(() => _elegirPor = s.first),
      ),
      const SizedBox(height: 8),
      Text(
        'Marca uno o varios ${porChofer ? 'choferes' : 'camiones'}. Al cambiar '
        'la selección, el origen o el destino, los puntos se reparten de nuevo.',
      ),
      const SizedBox(height: 8),
      _paraTodos(estado),
      if (estado.elegidos.isNotEmpty)
        Wrap(
          spacing: 8,
          children: <Widget>[
            TextButton.icon(
              onPressed: () => setState(
                () => _abiertos.addAll(<int>[
                  for (final e in estado.elegidos) e.choferId,
                ]),
              ),
              icon: const Icon(Icons.unfold_more_rounded),
              label: const Text('Desplegar todos'),
            ),
            TextButton.icon(
              onPressed: () => setState(_abiertos.clear),
              icon: const Icon(Icons.unfold_less_rounded),
              label: const Text('Contraer todos'),
            ),
          ],
        ),
      const SizedBox(height: 8),
      if (ordenadas.isEmpty)
        EcoEstadoVacio(
          mensaje: porChofer
              ? 'No hay choferes registrados.'
              : 'No hay camiones registrados.',
        ),
      for (final _Fila f in ordenadas)
        Padding(
          key: ValueKey<String>(
            porChofer ? 'c${f.chofer?.id}' : 'm${f.camion?.id}',
          ),
          padding: const EdgeInsets.only(bottom: 10),
          child: _tarjeta(f, estado, referencias),
        ),
    ];
  }

  Widget _tarjeta(
    _Fila fila,
    EstadoReparto estado,
    Map<ChoferElegido, CamionEnMapa> referencias,
  ) {
    final chofer = fila.chofer;
    final camion = fila.camion;
    final motivo = fila.motivo;
    final elegido = fila.elegido;
    final porChofer = _elegirPor == ElegirPor.chofer;
    final id = elegido?.choferId;
    final propios = id == null ? const <PuntoPropuesto>[] : estado.paradas(id);
    final llenos = propios.where((p) => p.lleno).length;
    final abierto = id != null && _abiertos.contains(id);
    final personalizado = id != null && estado.propios.containsKey(id);
    final espera = id != null && estado.esperaSeleccion(id);
    final automatico = estado.modo == ModoPuntos.automatico;
    final titulo = porChofer
        ? chofer!.nombre
        : '${camion!.patente} · ${camion.marca} ${camion.modelo}';
    // Un chofer que no se puede marcar solo muestra el motivo.
    final soloMotivo = porChofer && motivo != null && elegido == null;
    final pedidos = id == null ? 0 : estado.cantidadDe(id);
    final detalle = <String>[
      if (porChofer && camion != null && !soloMotivo)
        'Camión ${camion.patente}',
      if (!porChofer && chofer != null) 'Chofer ${chofer.nombre}',
      if (elegido != null && !espera)
        '${automatico && propios.length < pedidos ? '${propios.length} de $pedidos' : '${propios.length}'} '
            'puntos ($llenos Lleno, ${propios.length - llenos} Alto)',
      ?motivo,
    ].join(' · ');
    final nombre = chofer?.nombre ?? titulo;

    ChoferElegido pareja(Chofer c, Camion m) => ChoferElegido(
      choferId: c.id,
      nombre: c.nombre,
      camionId: m.id,
      patente: m.patente,
      color: elegido?.color ?? 0,
    );

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: elegido != null,
            onChanged: elegido == null && motivo != null
                ? null
                : (_) => _notifier.alternar(
                    choferId: elegido?.choferId ?? chofer!.id,
                    nombre: elegido?.nombre ?? chofer!.nombre,
                    camionId: elegido?.camionId ?? camion!.id,
                    patente: elegido?.patente ?? camion!.patente,
                  ),
            secondary: chofer == null
                ? const Icon(Icons.local_shipping_outlined, size: 32)
                : EcoChoferAvatar(config: chofer.avatar, size: 44),
            title: Row(
              spacing: 8,
              children: <Widget>[
                if (elegido != null) _numero(elegido.color),
                Expanded(child: Text(titulo)),
              ],
            ),
            subtitle: Text(detalle),
          ),
          if (elegido != null && chofer != null && camion != null) ...<Widget>[
            if (fila.camionesLibres.isNotEmpty)
              _cambiarPareja<Camion>(
                'Cambiar camión',
                fila.camionesLibres,
                (m) => m.patente,
                (m) => _notifier.cambiarPareja(
                  elegido.choferId,
                  pareja(chofer, m),
                ),
              ),
            if (fila.choferesLibres.isNotEmpty)
              _cambiarPareja<Chofer>(
                'Cambiar chofer',
                fila.choferesLibres,
                (c) => c.nombre,
                (c) => _notifier.cambiarPareja(
                  elegido.choferId,
                  pareja(c, camion),
                ),
              ),
            if (espera)
              const Text(
                'Sin ubicación del chofer: la selección y el recorrido se harán '
                'cuando active el GPS',
              )
            else
              Text(
                estado.calculando &&
                        estado.calculable(elegido.choferId) &&
                        !estado.calles.containsKey(
                          estado.clave(elegido.choferId),
                        )
                    ? 'Calculando recorrido…'
                    : _medidas(estado.estimacion(elegido.choferId)),
              ),
            if (referencias[elegido] case final CamionEnMapa c)
              Text(
                'En el mapa: última posición conocida del camión '
                '(${c.descripcionAntiguedad.toLowerCase()}), solo como '
                'referencia.',
              ),
            Text(
              _lineaExtremos(estado.trayecto(elegido.choferId)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (automatico) _cantidadPropia(estado, elegido),
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: <Widget>[
                if (estado.faltantes(elegido.choferId) > 0)
                  OutlinedButton.icon(
                    onPressed: () => _notifier.completar(elegido.choferId),
                    icon: const Icon(Icons.playlist_add_rounded),
                    label: Text('Completar hasta $pedidos'),
                  ),
                if (personalizado)
                  const Chip(
                    avatar: Icon(Icons.tune_rounded, size: 18),
                    label: Text('Personalizado'),
                  ),
                Tooltip(
                  message: 'Cambiar origen o destino de $nombre',
                  child: TextButton.icon(
                    onPressed: () => _cambiarTrayecto(elegido),
                    icon: const Icon(Icons.edit_location_alt_outlined),
                    label: const Text('Origen y destino'),
                  ),
                ),
                IconButton(
                  tooltip:
                      '${abierto ? 'Contraer' : 'Desplegar'} paradas de $nombre',
                  icon: Icon(
                    abierto
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                  onPressed: () => setState(() {
                    if (!_abiertos.remove(elegido.choferId)) {
                      _abiertos.add(elegido.choferId);
                    }
                  }),
                ),
              ],
            ),
          ],
          if (abierto)
            for (var i = 0; i < propios.length; i++)
              _parada(estado, propios[i], '${i + 1}.', id),
        ],
      ),
    );
  }

  Widget _cambiarPareja<T>(
    String texto,
    List<T> opciones,
    String Function(T) nombre,
    ValueChanged<T> elegir,
  ) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: PopupMenuButton<T>(
      tooltip: texto,
      onSelected: elegir,
      itemBuilder: (BuildContext ctx) => <PopupMenuEntry<T>>[
        for (final T o in opciones)
          PopupMenuItem<T>(value: o, child: Text(nombre(o))),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: <Widget>[const Icon(Icons.swap_horiz_rounded), Text(texto)],
        ),
      ),
    ),
  );

  Widget _cantidadPropia(EstadoReparto estado, ChoferElegido e) {
    final valor = estado.cantidadDe(e.choferId);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: <Widget>[
        const Text('Puntos para este chofer:'),
        IconButton(
          tooltip: 'Menos puntos para ${e.nombre}',
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: valor > 1
              ? () => _notifier.cantidadDe(e.choferId, valor - 1)
              : null,
        ),
        Text('$valor', style: const TextStyle(fontWeight: FontWeight.w800)),
        IconButton(
          tooltip: 'Más puntos para ${e.nombre}',
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: valor < estado.maximo
              ? () => _notifier.cantidadDe(e.choferId, valor + 1)
              : null,
        ),
        if (estado.cantidades.containsKey(e.choferId))
          TextButton(
            onPressed: () => _notifier.cantidadDe(e.choferId, null),
            child: const Text('Usar la general'),
          ),
      ],
    );
  }

  Future<void> _cambiarTrayecto(ChoferElegido elegido) async {
    final id = elegido.choferId;
    await showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => Consumer(
        builder: (BuildContext ctx, WidgetRef ref, _) {
          final estado = ref.watch(repartoProvider(_fecha));
          return AlertDialog(
            title: Text('Origen y destino de ${elegido.nombre}'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: SelectorTrayecto(
                  valor: estado.trayecto(id),
                  onCambio: (Trayecto t) => _notifier.personalizar(id, t),
                ),
              ),
            ),
            actions: <Widget>[
              if (estado.propios.containsKey(id))
                TextButton(
                  onPressed: () => _notifier.personalizar(id, null),
                  child: const Text('Usar el de todos'),
                ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Listo'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _numero(int color) => Container(
    width: 26,
    height: 26,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: colorDeChofer(color),
      shape: BoxShape.circle,
    ),
    child: Text(
      '${color + 1}',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _parada(
    EstadoReparto estado,
    PuntoPropuesto p,
    String orden,
    int? actual,
  ) {
    // A quien espera su GPS en automático no se le puede pasar un punto.
    final destinos = <ChoferElegido>[
      for (final e in estado.elegidos)
        if (e.choferId != actual && !estado.esperaSeleccion(e.choferId)) e,
    ];
    return ListTile(
      key: ValueKey<int>(p.id),
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Text(orden, style: const TextStyle(fontSize: 14)),
      title: Text(p.nombre, style: const TextStyle(fontSize: 14)),
      subtitle: Text(
        '${p.lleno ? 'Lleno' : 'Alto'} · ${p.porcentaje} %',
        style: const TextStyle(fontSize: 14),
      ),
      trailing: destinos.isEmpty && actual == null
          ? null
          : PopupMenuButton<int>(
              tooltip: 'Ajustar ${p.nombre}',
              icon: const Icon(Icons.swap_horiz_rounded),
              onSelected: (int destino) => destino == _quitar
                  ? _notifier.quitar(p)
                  : _notifier.mover(p, destino),
              itemBuilder: (BuildContext ctx) => <PopupMenuEntry<int>>[
                for (final ChoferElegido e in destinos)
                  PopupMenuItem<int>(
                    value: e.choferId,
                    child: Text('Pasar a ${e.nombre}'),
                  ),
                if (actual != null)
                  const PopupMenuItem<int>(
                    value: _quitar,
                    child: Text('Quitar de la ruta'),
                  ),
              ],
            ),
    );
  }

  Widget _sinAsignar(EstadoReparto estado) {
    final libres = estado.sinAsignar;
    return EcoCard(
      child: ExpansionTile(
        title: Text(
          'Puntos sin asignar (${libres.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        tilePadding: EdgeInsets.zero,
        shape: const Border(),
        collapsedShape: const Border(),
        children: <Widget>[
          SizedBox(
            height: math.min(libres.length * 64, 320).toDouble(),
            child: ListView.builder(
              itemCount: libres.length,
              itemBuilder: (BuildContext ctx, int i) =>
                  _parada(estado, libres[i], '–', null),
            ),
          ),
        ],
      ),
    );
  }

  String _lineaExtremos(Trayecto t) {
    final origen = t.origen;
    final destino = t.destino;
    return 'Origen: '
        '${origen == null ? 'GPS del chofer' : nombreDeLugar(ref, origen)}'
        ' · Destino: '
        '${destino == null ? 'Planta Terranova' : nombreDeLugar(ref, destino)}';
  }

  Widget _leyenda(
    EstadoReparto estado,
    Map<ChoferElegido, CamionEnMapa> referencias,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final sinAsignar = estado.sinAsignar.length;
    Widget item(Widget marca, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: <Widget>[
        marca,
        Flexible(child: Text(texto, style: const TextStyle(fontSize: 14))),
      ],
    );
    return Semantics(
      container: true,
      label: 'Leyenda del mapa',
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: <Widget>[
          for (final ChoferElegido e in estado.elegidos)
            item(_numero(e.color), e.nombre),
          item(
            SizedBox.square(
              dimension: 22,
              child: CustomPaint(
                painter: BordePunteado(scheme.outline),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            'Sin asignar ($sinAsignar)',
          ),
          item(
            Icon(Icons.factory_rounded, size: 20, color: scheme.secondary),
            'Planta Terranova',
          ),
          item(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.trip_origin_rounded,
                  size: 20,
                  color: context.eco.info,
                ),
                Icon(Icons.flag_rounded, size: 20, color: scheme.primary),
              ],
            ),
            'Origen/Destino elegido',
          ),
          if (referencias.isNotEmpty)
            item(
              const Icon(Icons.location_searching_rounded, size: 20),
              'Última posición conocida (referencia)',
            ),
        ],
      ),
    );
  }

  Widget _mapa(
    EstadoReparto estado,
    Map<ChoferElegido, CamionEnMapa> referencias, {
    required bool expandir,
  }) {
    final scheme = Theme.of(context).colorScheme;
    MapaMarcador marcador(PuntoPropuesto p, ChoferElegido? e) {
      final manual = estado.modo == ModoPuntos.manual;
      final marcado = manual && estado.marcados.contains(p.id);
      final libre = e == null && !marcado;
      return MapaMarcador(
        posicion: p.posicion,
        descripcion:
            '${p.nombre}: '
            '${e?.nombre ?? (marcado ? 'marcado' : 'sin asignar')}',
        fondo: e != null
            ? colorDeChofer(e.color)
            : libre
            ? scheme.surfaceContainerHighest
            : scheme.primary,
        texto: e != null
            ? Colors.white
            : libre
            ? scheme.onSurface
            : scheme.onPrimary,
        borde: libre ? scheme.outline : Colors.white,
        punteado: libre,
        etiqueta: e != null
            ? '${e.color + 1}'
            : libre
            ? '–'
            : '✓',
        onTap: manual
            ? () => _notifier.marcar(<int>[p.id], marcado: !marcado)
            : null,
      );
    }

    MapaMarcador extremo(GeoPunto p, {required bool destino, String? de}) =>
        marcadorExtremo(
          context,
          p,
          destino: destino,
          de: de,
          lugar: nombreDeLugar(ref, p),
        );
    final general = estado.general;
    final lineas = <Polyline>[
      for (final ChoferElegido e in estado.elegidos)
        if (_recorrido(estado, e.choferId) case final List<LatLng> linea
            when linea.length > 1)
          Polyline(
            points: linea,
            strokeWidth: 4,
            color: colorDeChofer(e.color),
          ),
    ];
    return EcoMap(
      semanticLabel: 'Mapa de la propuesta de rutas',
      expandirAlto: expandir,
      claveEncuadre: estado.elegidos.length,
      capaRuta: PolylineLayer(polylines: lineas),
      marcadores: <MapaMarcador>[
        marcadorPlanta(context),
        if (general.origen case final GeoPunto o) extremo(o, destino: false),
        if (general.destino case final GeoPunto d) extremo(d, destino: true),
        for (final ChoferElegido e in estado.elegidos) ...<MapaMarcador>[
          if (estado.origenConocido(e.choferId) case final GeoPunto o
              when o != general.origen)
            extremo(o, destino: false, de: e.nombre),
          if (estado.trayecto(e.choferId).destino case final GeoPunto d
              when d != general.destino)
            extremo(d, destino: true, de: e.nombre),
        ],
        for (final MapEntry<ChoferElegido, CamionEnMapa> r
            in referencias.entries)
          MapaMarcador(
            posicion: r.value.posicion!,
            descripcion:
                'Última posición conocida de ${r.key.nombre} (referencia)',
            fondo: scheme.surface,
            texto: colorDeChofer(r.key.color),
            borde: colorDeChofer(r.key.color),
            punteado: true,
            icono: Icons.location_searching_rounded,
          ),
        for (final p in estado.sinAsignar) marcador(p, null),
        for (final ChoferElegido e in estado.elegidos)
          for (final p in estado.de(e.choferId)) marcador(p, e),
      ],
    );
  }

  /// Por calles si el servidor ya respondió; si no, líneas entre paradas. Sin
  /// origen conocido todavía no hay recorrido.
  List<LatLng> _recorrido(EstadoReparto estado, int choferId) {
    final estimacion = estado.estimacion(choferId);
    // Sin cálculo por calles con demasiadas paradas no se dibuja la línea.
    if (estimacion.pendiente || estado.de(choferId).length > estado.maximo) {
      return const <LatLng>[];
    }
    final codificada = estimacion.polilinea;
    final origen = estado.origenConocido(choferId);
    final puntos = codificada != null
        ? decodePolyline(codificada)
        : <GeoPunto>[
            if (origen != null && estado.de(choferId).isNotEmpty) ...<GeoPunto>[
              origen,
              for (final p in estado.paradas(choferId)) p.posicion,
              estado.trayecto(choferId).destino ?? plantaTerranova,
            ],
          ];
    return <LatLng>[
      for (final GeoPunto p in lineaSegura(puntos))
        LatLng(p.latitud, p.longitud),
    ];
  }

  Widget _pie(
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final errores = <String>[
      ...estado.impedimentos,
      // Un elegido pudo dejar de estar libre desde que se marcó.
      for (final Chofer c in choferes)
        if (estado.elegidos.any((e) => e.choferId == c.id))
          if (motivoNoElegible(c, camiones) case final String motivo)
            '${c.nombre}: $motivo. Desmárcalo.',
    ];
    final aviso = avisoDesbalance(estado.porChofer);
    final mensajes = <(String, Color)>[
      if (_error != null) (_error!, scheme.error),
      for (final String m in errores) (m, scheme.error),
      if (aviso != null) (aviso, context.eco.pendiente),
    ];
    return Material(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: <Widget>[
            if (mensajes.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 96),
                child: SingleChildScrollView(
                  child: Column(
                    children: <Widget>[
                      for (final (String texto, Color color) in mensajes)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: <Widget>[
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: color,
                            ),
                            Flexible(child: Text(texto)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            if (estado.calculando)
              const Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: <Widget>[
                  SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  Text('Calculando recorrido…'),
                ],
              ),
            FilledButton.icon(
              onPressed: _creando || errores.isNotEmpty
                  ? null
                  : () => _confirmar(estado),
              icon: _creando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                'Confirmar y crear ${estado.elegidos.length} ruta(s)',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _medidas(EstimacionRuta e) => e.pendiente
    ? 'Recorrido pendiente: se calculará cuando active el GPS · — km, — min'
    : '${e.km.toStringAsFixed(1).replaceAll('.', ',')} km, ${e.minutos} min '
          'estimados';

String _extremos(Trayecto t) =>
    'de ${t.origen == null ? 'GPS del chofer' : 'punto en el mapa'} a '
    '${t.destino == null ? 'Planta Terranova' : 'punto en el mapa'}';

class _Fila {
  const _Fila({
    this.chofer,
    this.camion,
    this.elegido,
    this.motivo,
    this.camionesLibres = const <Camion>[],
    this.choferesLibres = const <Chofer>[],
  });

  final Chofer? chofer;
  final Camion? camion;
  final ChoferElegido? elegido;
  final String? motivo;

  /// Alternativas cuando la pareja no es fija.
  final List<Camion> camionesLibres;
  final List<Chofer> choferesLibres;
}

/// Opción «Quitar de la ruta» del menú de una parada.
const int _quitar = -1;
