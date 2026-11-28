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
import '../../navegacion/domain/geo.dart';
import '../application/reparto_notifier.dart';
import '../domain/pareja_asignacion.dart';
import '../domain/planta.dart';
import '../domain/polyline.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'mapa_extremos.dart';

/// «Rutas para varios choferes»: al elegir choferes los puntos Alto y Lleno se
/// reparten al instante; la propuesta se puede ajustar y recién entonces crear.
class RutasMultiplesScreen extends ConsumerStatefulWidget {
  const RutasMultiplesScreen({super.key, required this.fecha});

  final DateTime fecha;

  @override
  ConsumerState<RutasMultiplesScreen> createState() =>
      _RutasMultiplesScreenState();
}

class _RutasMultiplesScreenState extends ConsumerState<RutasMultiplesScreen> {
  final _tope = TextEditingController();
  bool _creando = false;
  String? _error;
  ModoSeleccion _modo = ModoSeleccion.chofer;

  /// Choferes con la lista de paradas desplegada (todas cerradas al abrir).
  final Set<int> _abiertos = <int>{};

  late final String _fecha = fechaApi(widget.fecha);

  @override
  void dispose() {
    _tope.dispose();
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
                  '${e.nombre} (${e.patente}): '
                  '${estado.de(e.choferId).length} puntos, '
                  '${_medidas(estado.estimacion(e.choferId))}, '
                  '${_extremos(estado.trayecto(e.choferId))}',
                ),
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
      appBar: AppBar(title: Text('Rutas para varios choferes · $_fecha')),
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
        final lista = <Widget>[
          _campoTope(datos, estado),
          _paraTodos(estado),
          ..._listaChoferes(datos, choferes, camiones, estado),
          if (estado.sinAsignar.isNotEmpty) _sinAsignar(estado),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _resumen(datos, estado),
            Expanded(
              child: ancho
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Expanded(
                          flex: 2,
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: lista,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                            child: _mapa(datos, estado, expandir: true),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: <Widget>[
                        _mapa(datos, estado, expandir: false),
                        const SizedBox(height: 12),
                        ...lista,
                      ],
                    ),
            ),
            _pie(datos, choferes, camiones, estado),
          ],
        );
      },
    );
  }

  Widget _resumen(PuntosParaRepartir datos, EstadoReparto estado) {
    final scheme = Theme.of(context).colorScheme;
    Widget cifra(String titulo, String valor) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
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
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: <Widget>[
          cifra('Puntos activos', '${datos.activos}'),
          cifra(
            'Alto y Lleno',
            '${datos.alto + datos.lleno} '
                '(${datos.alto} Alto, ${datos.lleno} Lleno)',
          ),
          cifra('En otra ruta', '${datos.enOtraRuta}'),
          cifra('Por repartir', '${datos.puntos.length}'),
          cifra('Choferes elegidos', '${estado.elegidos.length}'),
        ],
      ),
    );
  }

  Widget _campoTope(PuntosParaRepartir datos, EstadoReparto estado) {
    final tope = estado.tope;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _tope,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        onChanged: (String v) {
          final n = int.tryParse(v);
          _notifier.tope(n == null || n < 1 ? null : n);
        },
        decoration: InputDecoration(
          labelText: 'Tope de puntos por chofer (opcional)',
          helperMaxLines: 3,
          helperText: tope == null || estado.elegidos.isEmpty
              ? 'Sin tope se reparten todos en partes iguales.'
              : textoTope(
                  choferes: estado.elegidos.length,
                  tope: tope,
                  puntos: datos.puntos.length,
                ),
        ),
      ),
    );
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

  List<Widget> _listaChoferes(
    PuntosParaRepartir datos,
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
  ) {
    final porChofer = _modo == ModoSeleccion.chofer;
    final lleno = estado.elegidos.length >= datos.puntos.length;
    String? limite(Chofer? c, String? propio) {
      if (propio != null) {
        return propio;
      }
      if (datos.puntos.isEmpty) {
        return 'No hay puntos para repartir';
      }
      return lleno && !estado.elegidos.any((e) => e.choferId == c?.id)
          ? 'No quedan puntos para otro chofer'
          : null;
    }

    // Una fila por chofer o por camión, según el modo.
    final filas = <_Fila>[
      if (porChofer)
        for (final Chofer c in choferes)
          _Fila(
            chofer: c,
            camion: camiones.where((m) => m.id == c.camionId).firstOrNull,
            motivo: motivoNoElegible(c, camiones),
          )
      else
        for (final Camion m in camiones)
          _Fila(
            chofer: choferes.where((c) => c.id == m.choferId).firstOrNull,
            camion: m,
            motivo: motivoCamionNoElegible(m, choferes, camiones),
          ),
    ];
    final ordenadas = <_Fila>[
      ...filas.where((f) => f.motivo == null),
      ...filas.where((f) => f.motivo != null),
    ];

    return <Widget>[
      SegmentedButton<ModoSeleccion>(
        showSelectedIcon: false,
        segments: const <ButtonSegment<ModoSeleccion>>[
          ButtonSegment<ModoSeleccion>(
            value: ModoSeleccion.chofer,
            icon: Icon(Icons.badge_outlined),
            label: Text('Elegir por chofer'),
          ),
          ButtonSegment<ModoSeleccion>(
            value: ModoSeleccion.camion,
            icon: Icon(Icons.local_shipping_outlined),
            label: Text('Elegir por camión'),
          ),
        ],
        selected: <ModoSeleccion>{_modo},
        onSelectionChanged: (Set<ModoSeleccion> s) =>
            setState(() => _modo = s.first),
      ),
      const SizedBox(height: 8),
      Text(
        'Marca los ${porChofer ? 'choferes' : 'camiones'}. Al cambiarlos o '
        'cambiar el tope, el origen o el destino, los puntos se reparten de '
        'nuevo.',
      ),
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
          key: ValueKey<String>('${f.chofer?.id}-${f.camion?.id}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: _tarjeta(f, estado, limite(f.chofer, f.motivo)),
        ),
    ];
  }

  Widget _tarjeta(_Fila fila, EstadoReparto estado, String? motivo) {
    final chofer = fila.chofer;
    final camion = fila.camion;
    final porChofer = _modo == ModoSeleccion.chofer;
    final elegido = chofer == null
        ? null
        : estado.elegidos.where((e) => e.choferId == chofer.id).firstOrNull;
    final propios = elegido == null
        ? const <PuntoPropuesto>[]
        : estado.paradas(elegido.choferId);
    final llenos = propios.where((p) => p.lleno).length;
    final abierto = elegido != null && _abiertos.contains(elegido.choferId);
    final personalizado =
        elegido != null && estado.propios.containsKey(elegido.choferId);
    final titulo = porChofer
        ? chofer!.nombre
        : '${camion!.patente} · ${camion.marca} ${camion.modelo}';
    // Un chofer que no se puede marcar solo muestra el motivo.
    final soloMotivo = porChofer && motivo != null && elegido == null;
    final detalle = <String>[
      if (porChofer && camion != null && !soloMotivo)
        'Camión ${camion.patente}',
      if (!porChofer && chofer != null) 'Chofer ${chofer.nombre}',
      if (elegido != null) ...<String>[
        '${propios.length} puntos ($llenos Lleno, '
            '${propios.length - llenos} Alto)',
        _medidas(estado.estimacion(elegido.choferId)),
        _extremos(estado.trayecto(elegido.choferId)),
        if (personalizado) 'Personalizado',
      ],
      ?motivo,
    ].join(' · ');
    final nombre = chofer?.nombre ?? titulo;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: elegido != null,
            onChanged: chofer == null || (motivo != null && elegido == null)
                ? null
                : (_) => _notifier.alternar(
                    choferId: chofer.id,
                    nombre: chofer.nombre,
                    camionId: camion?.id ?? elegido!.camionId,
                    patente: camion?.patente ?? elegido!.patente,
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
          if (elegido != null)
            Wrap(
              alignment: WrapAlignment.end,
              children: <Widget>[
                IconButton(
                  tooltip: 'Cambiar origen o destino de $nombre',
                  icon: const Icon(Icons.edit_location_alt_outlined),
                  onPressed: () => _cambiarTrayecto(elegido),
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
          if (abierto)
            for (var i = 0; i < propios.length; i++)
              _parada(estado, propios[i], '${i + 1}.', elegido.choferId),
        ],
      ),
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
            content: SingleChildScrollView(
              child: SelectorTrayecto(
                valor: estado.trayecto(id),
                onCambio: (Trayecto t) => _notifier.personalizar(id, t),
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
    final destinos = <ChoferElegido>[
      for (final e in estado.elegidos)
        if (e.choferId != actual) e,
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
      trailing: destinos.isEmpty
          ? null
          : PopupMenuButton<int>(
              tooltip: 'Mover ${p.nombre}',
              icon: const Icon(Icons.swap_horiz_rounded),
              onSelected: (int destino) => _notifier.mover(p, destino),
              itemBuilder: (BuildContext ctx) => <PopupMenuEntry<int>>[
                for (final ChoferElegido e in destinos)
                  PopupMenuItem<int>(
                    value: e.choferId,
                    child: Text('Pasar a ${e.nombre}'),
                  ),
              ],
            ),
    );
  }

  Widget _sinAsignar(EstadoReparto estado) => EcoCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Puntos sin asignar (${estado.sinAsignar.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        for (final PuntoPropuesto p in estado.sinAsignar)
          _parada(estado, p, '–', null),
      ],
    ),
  );

  Widget _mapa(
    PuntosParaRepartir datos,
    EstadoReparto estado, {
    required bool expandir,
  }) {
    final scheme = Theme.of(context).colorScheme;
    MapaMarcador marcador(PuntoPropuesto p, ChoferElegido? e) => MapaMarcador(
      posicion: p.posicion,
      descripcion: '${p.nombre}: ${e?.nombre ?? 'sin asignar'}',
      fondo: e == null ? scheme.surface : colorDeChofer(e.color),
      texto: e == null ? scheme.onSurface : Colors.white,
      borde: e == null ? scheme.outline : Colors.white,
      etiqueta: e == null ? '–' : '${e.color + 1}',
    );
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
        for (final ChoferElegido e in estado.elegidos) ...<MapaMarcador>[
          if (estado.origenConocido(e.choferId) case final GeoPunto o)
            marcadorExtremo(context, o, destino: false, de: e.nombre),
          if (estado.trayecto(e.choferId).destino case final GeoPunto d)
            marcadorExtremo(context, d, destino: true, de: e.nombre),
        ],
        if (estado.elegidos.isEmpty)
          for (final p in datos.puntos) marcador(p, null),
        for (final ChoferElegido e in estado.elegidos)
          for (final p in estado.de(e.choferId)) marcador(p, e),
        if (estado.elegidos.isNotEmpty)
          for (final p in estado.sinAsignar) marcador(p, null),
      ],
    );
  }

  /// Por calles si el servidor ya respondió; si no, líneas entre paradas. Sin
  /// origen conocido todavía no hay recorrido.
  List<LatLng> _recorrido(EstadoReparto estado, int choferId) {
    final estimacion = estado.estimacion(choferId);
    final codificada = estimacion.polilinea;
    final origen = estado.origenConocido(choferId);
    final puntos = codificada != null
        ? decodePolyline(codificada)
        : <GeoPunto>[
            if (!estimacion.pendiente &&
                origen != null &&
                estado.de(choferId).isNotEmpty) ...<GeoPunto>[
              origen,
              for (final p in estado.de(choferId)) p.posicion,
              estado.trayecto(choferId).destino ?? plantaTerranova,
            ],
          ];
    return <LatLng>[
      for (final GeoPunto p in lineaSegura(puntos))
        LatLng(p.latitud, p.longitud),
    ];
  }

  Widget _pie(
    PuntosParaRepartir datos,
    List<Chofer> choferes,
    List<Camion> camiones,
    EstadoReparto estado,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final errores = <String>[
      ...impedimentos(
        disponibles: datos.puntos.length,
        porChofer: estado.porChofer,
        sinAsignar: estado.sinAsignar.length,
        tope: estado.tope,
      ),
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
              label: Text('Confirmar y crear ${estado.elegidos.length} rutas'),
            ),
          ],
        ),
      ),
    );
  }
}

String _medidas(EstimacionRuta e) => e.pendiente
    ? 'Pendiente de ubicación'
    : '${e.km.toStringAsFixed(1).replaceAll('.', ',')} km, ${e.minutos} min '
          'estimados';

String _extremos(Trayecto t) =>
    'de ${t.origen == null ? 'GPS del chofer' : 'punto en el mapa'} a '
    '${t.destino == null ? 'Planta Terranova' : 'punto en el mapa'}';

class _Fila {
  const _Fila({this.chofer, this.camion, this.motivo});

  final Chofer? chofer;
  final Camion? camion;
  final String? motivo;
}
