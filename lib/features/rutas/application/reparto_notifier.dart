import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../camiones/application/camiones_notifier.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../domain/planta.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'rutas_notifier.dart';

/// Puntos que se pueden repartir en la fecha (`AAAA-MM-DD`).
final puntosParaRepartirProvider = FutureProvider.autoDispose
    .family<PuntosParaRepartir, String>((ref, fecha) async {
      final json =
          await ref
                  .watch(apiClientProvider)
                  .send(
                    'GET',
                    '/rutas/multiples/disponibles?fecha_programada=$fecha',
                  )
              as Map<String, dynamic>;
      return PuntosParaRepartir.fromJson(json['data'] as Map<String, dynamic>);
    });

/// Un chofer elegido y su camión asignado.
class ChoferElegido {
  const ChoferElegido({
    required this.choferId,
    required this.nombre,
    required this.camionId,
    required this.patente,
    required this.color,
  });

  final int choferId;
  final String nombre;
  final int camionId;
  final String patente;

  /// Índice de color y número en el mapa; no cambia mientras siga elegido.
  final int color;
}

/// Propuesta en edición.
class EstadoReparto {
  const EstadoReparto({
    this.elegidos = const <ChoferElegido>[],
    this.tope,
    this.puntos = const <int, List<PuntoPropuesto>>{},
    this.sinAsignar = const <PuntoPropuesto>[],
    this.calles = const <String, EstimacionRuta>{},
    this.general = const Trayecto(),
    this.propios = const <int, Trayecto>{},
    this.origenesGps = const <int, GeoPunto>{},
  });

  final List<ChoferElegido> elegidos;
  final int? tope;

  /// Chofer → puntos en orden de visita.
  final Map<int, List<PuntoPropuesto>> puntos;
  final List<PuntoPropuesto> sinAsignar;

  /// Cálculos por calles ya recibidos, por chofer, trayecto y puntos.
  final Map<String, EstimacionRuta> calles;

  /// Origen y destino «para todos».
  final Trayecto general;

  /// Choferes con origen o destino personalizado.
  final Map<int, Trayecto> propios;
  final Map<int, GeoPunto> origenesGps;

  Trayecto trayecto(int choferId) => propios[choferId] ?? general;

  /// Desde dónde parte el chofer; null si aún no se conoce su GPS.
  GeoPunto? origenConocido(int choferId) =>
      trayecto(choferId).origen ?? origenesGps[choferId];

  String clave(int choferId) =>
      '$choferId:${trayecto(choferId).clave}:'
      '${(<int>[for (final p in de(choferId)) p.id]..sort()).join(',')}';

  List<PuntoPropuesto> de(int choferId) =>
      puntos[choferId] ?? const <PuntoPropuesto>[];

  EstimacionRuta estimacion(int choferId) {
    if (calles[clave(choferId)] case final EstimacionRuta calculada) {
      return calculada;
    }
    final origen = origenConocido(choferId);
    return origen == null
        ? const EstimacionRuta(km: 0, minutos: 0, pendiente: true)
        : EstimacionRuta.local(
            de(choferId),
            origen: origen,
            destino: trayecto(choferId).destino ?? plantaTerranova,
          );
  }

  /// Puntos del chofer en el orden del servidor si ya llegó.
  List<PuntoPropuesto> paradas(int choferId) {
    final propios = de(choferId);
    final orden = estimacion(choferId).puntoIds;
    if (orden == null) {
      return propios;
    }
    final porId = <int, PuntoPropuesto>{for (final p in propios) p.id: p};
    return <PuntoPropuesto>[for (final int id in orden) ?porId[id]];
  }

  Map<String, int> get porChofer => <String, int>{
    for (final e in elegidos) e.nombre: de(e.choferId).length,
  };

  Map<String, Object?> cuerpo(String fecha, [Iterable<ChoferElegido>? solo]) =>
      <String, Object?>{
        'fecha_programada': fecha,
        'rutas': <Map<String, Object?>>[
          for (final e in solo ?? elegidos)
            <String, Object?>{
              'chofer_id': e.choferId,
              'camion_id': e.camionId,
              'punto_ids': <int>[for (final p in paradas(e.choferId)) p.id],
              ...trayecto(e.choferId).toJson(),
            },
        ],
      };

  EstadoReparto copiar({
    Map<int, List<PuntoPropuesto>>? puntos,
    List<PuntoPropuesto>? sinAsignar,
    Map<String, EstimacionRuta>? calles,
  }) => EstadoReparto(
    elegidos: elegidos,
    tope: tope,
    puntos: puntos ?? this.puntos,
    sinAsignar: sinAsignar ?? this.sinAsignar,
    calles: calles ?? this.calles,
    general: general,
    propios: propios,
    origenesGps: origenesGps,
  );
}

final repartoProvider = NotifierProvider.autoDispose
    .family<RepartoNotifier, EstadoReparto, String>(RepartoNotifier.new);

/// Reparte al instante en el panel y luego pide al servidor el recorrido por
/// calles de las rutas que cambiaron. Nada se crea hasta [confirmar].
class RepartoNotifier extends Notifier<EstadoReparto> {
  RepartoNotifier(this.fecha);

  final String fecha;
  Timer? _espera;

  static const Duration esperaCalculo = Duration(milliseconds: 500);

  List<PuntoPropuesto> get _disponibles =>
      ref.read(puntosParaRepartirProvider(fecha)).value?.puntos ??
      const <PuntoPropuesto>[];

  @override
  EstadoReparto build() {
    ref
      ..onDispose(() => _espera?.cancel())
      ..listen(puntosParaRepartirProvider(fecha), (_, next) {
        // Cambiaron los puntos: se reparte de nuevo.
        if (next.hasValue && !next.isLoading) {
          final maximo = next.value!.puntos.length;
          _repartir(state.elegidos.take(maximo).toList(), state.tope);
        }
      });
    return const EstadoReparto();
  }

  void alternar({
    required int choferId,
    required String nombre,
    required int camionId,
    required String patente,
  }) {
    final actuales = state.elegidos;
    if (actuales.any((e) => e.choferId == choferId)) {
      _repartir(<ChoferElegido>[
        for (final e in actuales)
          if (e.choferId != choferId) e,
      ], state.tope);
      return;
    }
    if (actuales.length >= _disponibles.length) {
      return;
    }
    var color = 0;
    while (actuales.any((e) => e.color == color)) {
      color++;
    }
    _repartir(<ChoferElegido>[
      ...actuales,
      ChoferElegido(
        choferId: choferId,
        nombre: nombre,
        camionId: camionId,
        patente: patente,
        color: color,
      ),
    ], state.tope);
  }

  void tope(int? tope) => _repartir(state.elegidos, tope);

  /// Origen y destino para todos; reparte y calcula de nuevo.
  void general(Trayecto trayecto) =>
      _repartir(state.elegidos, state.tope, general: trayecto);

  /// Personaliza el trayecto de un chofer (null: vuelve al de todos).
  void personalizar(int choferId, Trayecto? trayecto) {
    final propios = <int, Trayecto>{...state.propios}..remove(choferId);
    if (trayecto != null && trayecto.clave != state.general.clave) {
      propios[choferId] = trayecto;
    }
    _repartir(state.elegidos, state.tope, propios: propios);
  }

  /// Pasa el punto al chofer [destino] y reordena ambas rutas.
  void mover(PuntoPropuesto punto, int destino) {
    final puntos = <int, List<PuntoPropuesto>>{
      for (final e in state.elegidos)
        e.choferId: <PuntoPropuesto>[
          for (final p in state.de(e.choferId))
            if (p.id != punto.id) p,
        ],
    };
    puntos[destino] = <PuntoPropuesto>[...puntos[destino]!, punto];
    for (final id in puntos.keys.toList()) {
      if (puntos[id]!.length != state.de(id).length) {
        puntos[id] = ordenarVisita(
          puntos[id]!,
          state.origenConocido(id) ?? plantaTerranova,
        );
      }
    }
    state = state.copiar(
      puntos: puntos,
      sinAsignar: <PuntoPropuesto>[
        for (final p in state.sinAsignar)
          if (p.id != punto.id) p,
      ],
    );
    _programarCalculo();
  }

  void _repartir(
    List<ChoferElegido> elegidos,
    int? tope, {
    Trayecto? general,
    Map<int, Trayecto>? propios,
  }) {
    final base = EstadoReparto(
      elegidos: elegidos,
      tope: tope,
      calles: state.calles,
      general: general ?? state.general,
      propios: propios ?? state.propios,
      origenesGps:
          ref.read(puntosParaRepartirProvider(fecha)).value?.origenesGps ??
          const <int, GeoPunto>{},
    );
    final grupos = repartir(
      _disponibles,
      elegidos.length,
      tope: tope,
      origenes: <GeoPunto?>[
        for (final e in elegidos) base.origenConocido(e.choferId),
      ],
    );
    state = base.copiar(
      puntos: <int, List<PuntoPropuesto>>{
        for (var i = 0; i < elegidos.length; i++)
          elegidos[i].choferId: grupos.rutas[i],
      },
      sinAsignar: elegidos.isEmpty
          ? const <PuntoPropuesto>[]
          : grupos.sinAsignar,
    );
    _programarCalculo();
  }

  void _programarCalculo() {
    _espera?.cancel();
    _espera = Timer(esperaCalculo, () => unawaited(_calcular()));
  }

  Future<void> _calcular() async {
    final pedido = state;
    final faltan = <ChoferElegido>[
      for (final e in pedido.elegidos)
        if (pedido.de(e.choferId).isNotEmpty &&
            !pedido.calles.containsKey(pedido.clave(e.choferId)))
          e,
    ];
    if (faltan.isEmpty) {
      return;
    }
    try {
      final json =
          await ref
                  .read(apiClientProvider)
                  .send(
                    'POST',
                    '/rutas/multiples/previsualizar',
                    body: pedido.cuerpo(fecha, faltan),
                  )
              as Map<String, dynamic>;
      if (!ref.mounted) {
        return;
      }
      final calles = <String, EstimacionRuta>{...state.calles};
      final rutas = (json['data'] as Map<String, dynamic>)['rutas'];
      for (final Object? r in rutas as List<dynamic>) {
        final m = r! as Map<String, dynamic>;
        final id = m['chofer_id'] as int;
        calles[pedido.clave(id)] = EstimacionRuta.fromJson(m);
      }
      state = state.copiar(calles: calles);
    } on ApiException catch (e) {
      // Sin cálculo se mantiene la estimación local; al confirmar se revalida.
      if (ref.mounted && e.statusCode == 409) {
        ref.invalidate(puntosParaRepartirProvider(fecha));
      }
    }
  }

  /// Crea las rutas y devuelve cuántas fueron. Lanza `ApiException`.
  Future<int> confirmar() async {
    final cuerpo = state.cuerpo(fecha);
    try {
      await ref
          .read(apiClientProvider)
          .send('POST', '/rutas/multiples', body: cuerpo);
    } on ApiException {
      if (ref.mounted) {
        ref
          ..invalidate(puntosParaRepartirProvider(fecha))
          ..invalidate(choferesProvider)
          ..invalidate(camionesProvider);
      }
      rethrow;
    }
    ref
      ..invalidate(rutasProvider)
      ..invalidate(choferesProvider)
      ..invalidate(camionesProvider);
    return (cuerpo['rutas']! as List<Object?>).length;
  }
}
