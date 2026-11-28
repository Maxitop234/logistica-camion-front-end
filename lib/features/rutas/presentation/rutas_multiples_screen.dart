import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/planta.dart';
import '../../../core/theme/colores_chofer.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../camiones/application/camiones_notifier.dart';
import '../../camiones/domain/camion.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../../choferes/domain/chofer.dart';
import '../application/rutas_notifier.dart';
import '../domain/reparto_rutas.dart';

/// «Generar rutas para varios choferes»: elegir choferes, revisar la
/// propuesta (editable) y recién entonces crear las rutas.
class RutasMultiplesScreen extends ConsumerStatefulWidget {
  const RutasMultiplesScreen({super.key, required this.fecha});

  final DateTime fecha;

  @override
  ConsumerState<RutasMultiplesScreen> createState() =>
      _RutasMultiplesScreenState();
}

class _RutasMultiplesScreenState extends ConsumerState<RutasMultiplesScreen> {
  final _maximo = TextEditingController(text: '15');

  /// Chofer elegido → camión.
  final Map<int, int> _elegidos = <int, int>{};
  Reparto? _reparto;
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _maximo.dispose();
    super.dispose();
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await accion();
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) {
      setState(() => _ocupado = false);
    }
  }

  Future<void> _proponer() => _ejecutar(() async {
    final maximo = int.tryParse(_maximo.text.trim());
    if (maximo == null || maximo < 1 || maximo > 200) {
      _error = 'Indica un máximo de puntos entre 1 y 200.';
      return;
    }
    final json =
        await ref
                .read(apiClientProvider)
                .send(
                  'POST',
                  '/rutas/multiples/previsualizar',
                  body: <String, Object?>{
                    'fecha_programada': fechaApi(widget.fecha),
                    'max_puntos': maximo,
                    'asignaciones': <Map<String, int>>[
                      for (final MapEntry<int, int> e in _elegidos.entries)
                        <String, int>{'chofer_id': e.key, 'camion_id': e.value},
                    ],
                  },
                )
            as Map<String, dynamic>;
    _reparto = Reparto.fromJson(json['data'] as Map<String, dynamic>);
  });

  Future<void> _crear() => _ejecutar(() async {
    final rutas = _reparto!.cuerpo();
    await ref
        .read(apiClientProvider)
        .send(
          'POST',
          '/rutas/multiples',
          body: <String, Object?>{
            'fecha_programada': fechaApi(widget.fecha),
            'rutas': rutas,
          },
        );
    ref
      ..invalidate(rutasProvider)
      ..invalidate(choferesProvider)
      ..invalidate(camionesProvider);
    if (mounted) {
      Navigator.of(context).pop(rutas.length);
    }
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reparto = _reparto;
    return Scaffold(
      appBar: AppBar(title: const Text('Rutas para varios choferes')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: <Widget>[
                  Text('Fecha de las rutas: ${fechaApi(widget.fecha)}'),
                  if (_error != null)
                    Text(_error!, style: TextStyle(color: scheme.error)),
                  if (_ocupado) const LinearProgressIndicator(),
                  if (reparto == null)
                    ..._seleccion()
                  else
                    ..._propuesta(reparto),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _seleccion() {
    final choferes = ref.watch(choferesProvider).value ?? const <Chofer>[];
    final camiones = ref.watch(camionesProvider).value ?? const <Camion>[];
    final disponibles = choferes
        .where((Chofer c) => c.isActive && c.disponible && c.rutaActiva == null)
        .toList();
    bool libre(Camion c) =>
        c.estadoOperativo == 'disponible' && c.rutaActiva == null;

    return <Widget>[
      const Text(
        'Elige los choferes disponibles. Los puntos Alto y Lleno se reparten '
        'por cercanía; nada se crea hasta que confirmes.',
      ),
      if (disponibles.isEmpty) const Text('No hay choferes disponibles.'),
      for (final Chofer chofer in disponibles)
        Builder(
          builder: (BuildContext context) {
            final propio = camiones
                .where((Camion c) => c.id == chofer.camionId)
                .firstOrNull;
            // Sin camión propio puede llevar uno libre sin chofer.
            final opciones = <Camion>[
              if (chofer.camionId == null)
                for (final Camion c in camiones)
                  if (libre(c) &&
                      c.choferId == null &&
                      (!_elegidos.containsValue(c.id) ||
                          _elegidos[chofer.id] == c.id))
                    c,
              if (propio != null && libre(propio)) propio,
            ];
            final marcado = _elegidos.containsKey(chofer.id);
            return EcoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(chofer.nombre),
                    subtitle: Text(
                      opciones.isEmpty
                          ? 'Sin camión disponible'
                          : 'Camión ${marcado ? camiones.firstWhere((Camion c) => c.id == _elegidos[chofer.id]).patente : opciones.first.patente}',
                    ),
                    value: marcado,
                    onChanged: opciones.isEmpty
                        ? null
                        : (bool? v) => setState(() {
                            v == true
                                ? _elegidos[chofer.id] = opciones.first.id
                                : _elegidos.remove(chofer.id);
                          }),
                  ),
                  if (marcado && opciones.length > 1)
                    EcoSelectField<int>(
                      label: 'Camión de ${chofer.nombre}',
                      value: _elegidos[chofer.id]!,
                      options: <int, String>{
                        for (final Camion c in opciones) c.id: c.patente,
                      },
                      onChanged: (int v) =>
                          setState(() => _elegidos[chofer.id] = v),
                    ),
                ],
              ),
            );
          },
        ),
      TextField(
        controller: _maximo,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Máximo de puntos por chofer',
        ),
      ),
      FilledButton.icon(
        onPressed: _ocupado || _elegidos.isEmpty ? null : _proponer,
        icon: const Icon(Icons.alt_route_rounded),
        label: const Text('Ver propuesta'),
      ),
    ];
  }

  List<Widget> _propuesta(Reparto reparto) {
    final scheme = Theme.of(context).colorScheme;

    Widget fila(PuntoPropuesto p, int? actual) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(p.nombre),
      subtitle: Text('${p.lleno ? 'Lleno' : 'Alto'} · ${p.porcentaje} %'),
      trailing: PopupMenuButton<int>(
        tooltip: 'Mover ${p.nombre}',
        icon: const Icon(Icons.swap_horiz_rounded),
        onSelected: (int destino) => setState(
          () => _reparto = reparto.mover(p, destino < 0 ? null : destino),
        ),
        itemBuilder: (BuildContext ctx) => <PopupMenuEntry<int>>[
          for (var i = 0; i < reparto.rutas.length; i++)
            if (i != actual)
              PopupMenuItem<int>(
                value: i,
                child: Text('${i + 1}. ${reparto.rutas[i].chofer}'),
              ),
          if (actual != null)
            const PopupMenuItem<int>(value: -1, child: Text('Dejar sin ruta')),
        ],
      ),
    );

    MapaMarcador marcador(PuntoPropuesto p, int? indice) => MapaMarcador(
      posicion: p.posicion,
      descripcion: indice == null
          ? '${p.nombre}: sin ruta'
          : '${p.nombre}: ${reparto.rutas[indice].chofer}',
      fondo: indice == null ? scheme.surface : colorDeChofer(indice),
      texto: indice == null ? scheme.onSurface : Colors.white,
      borde: indice == null ? scheme.outline : Colors.white,
      etiqueta: indice == null ? '–' : '${indice + 1}',
    );

    return <Widget>[
      EcoMap(
        semanticLabel: 'Mapa de la propuesta de rutas',
        marcadores: <MapaMarcador>[
          for (var i = 0; i < reparto.rutas.length; i++)
            for (final PuntoPropuesto p in reparto.rutas[i].puntos)
              marcador(p, i),
          for (final PuntoPropuesto p in reparto.sinAsignar) marcador(p, null),
        ],
      ),
      for (var i = 0; i < reparto.rutas.length; i++)
        EcoCard(
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: CircleAvatar(
              backgroundColor: colorDeChofer(i),
              foregroundColor: Colors.white,
              child: Text('${i + 1}'),
            ),
            title: Text(
              '${reparto.rutas[i].chofer} · ${reparto.rutas[i].patente}',
            ),
            subtitle: Text('${reparto.rutas[i].puntos.length} punto(s)'),
            children: <Widget>[
              for (final PuntoPropuesto p in reparto.rutas[i].puntos)
                fila(p, i),
            ],
          ),
        ),
      EcoCard(
        child: ExpansionTile(
          initiallyExpanded: reparto.sinAsignar.isNotEmpty,
          title: Text('Puntos sin ruta (${reparto.sinAsignar.length})'),
          children: <Widget>[
            for (final PuntoPropuesto p in reparto.sinAsignar) fila(p, null),
          ],
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: <Widget>[
          OutlinedButton(
            onPressed: _ocupado ? null : () => setState(() => _reparto = null),
            child: const Text('Volver'),
          ),
          FilledButton.icon(
            onPressed: _ocupado || reparto.cuerpo().isEmpty ? null : _crear,
            icon: const Icon(Icons.check_rounded),
            label: Text('Crear ${reparto.cuerpo().length} ruta(s)'),
          ),
        ],
      ),
    ];
  }
}
