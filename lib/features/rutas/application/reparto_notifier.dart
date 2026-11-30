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
    this.editadas = false,
    this.puntos = const <int, List<PuntoPropuesto>>{},
    this.sinAsignar = const <PuntoPropuesto>[],
    this.calles = const <String, EstimacionRuta>{},
    this.general = const Trayecto(),
    this.propios = const <int, Trayecto>{},
    this.datos,
    this.criterio = Criterio.llenos,
    this.criterios = const <int, Criterio>{},
    this.manuales = const <int>{},
  });

  /// Puntos y posiciones con que se armó la propuesta.
  final PuntosParaRepartir? datos;

  /// Criterio «para todos».
  final Criterio criterio;

  /// Choferes con un criterio propio.
  final Map<int, Criterio> criterios;

  /// Choferes cuyos puntos se asignaron a mano.
  final Set<int> manuales;

  final List<ChoferElegido> elegidos;

  /// El usuario cambió cantidades o asignó puntos a mano.
  final bool editadas;

  /// Chofer → puntos en orden de visita.
  final Map<int, List<PuntoPropuesto>> puntos;
  final List<PuntoPropuesto> sinAsignar;

  /// Cálculos por calles ya recibidos, por chofer, trayecto y puntos.
  final Map<String, EstimacionRuta> calles;

  /// Origen y destino «para todos».
  final Trayecto general;

  /// Choferes con origen o destino personalizado.
  final Map<int, Trayecto> propios;

  Map<int, GeoPunto> get origenesGps =>
      datos?.origenesGps ?? const <int, GeoPunto>{};

  Criterio criterioDe(int choferId) => criterios[choferId] ?? criterio;

  /// Desde dónde se mide la cercanía del chofer; null si no se sabe.
  GeoPunto? referencia(int choferId) =>
      datos?.referencia(choferId, trayecto(choferId).origen);

  /// Sin referencia no se puede elegir por cercanía.
  Criterio efectivo(int choferId) =>
      referencia(choferId) == null ? Criterio.llenos : criterioDe(choferId);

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

  /// Cuántos puntos puede tener el chofer sin quitar a los demás.
  int maximo(int choferId, int total) =>
      total -
      <int>[
        for (final e in elegidos)
          if (e.choferId != choferId) de(e.choferId).length,
      ].fold(0, (s, n) => s + n);

  Map<String, int> get porChofer => <String, int>{
    for (final e in elegidos) e.nombre: de(e.choferId).length,
  };

  /// Cuerpo de la creación o, con [solo], de la vista previa de esos choferes.
  /// Tras cualquier cambio a mano las listas se envían tal cual.
  Map<String, Object?> cuerpo(String fecha, [Iterable<ChoferElegido>? solo]) =>
      <String, Object?>{
        'fecha_programada': fecha,
        'rutas': <Map<String, Object?>>[
          for (final e in solo ?? elegidos)
            <String, Object?>{
              'chofer_id': e.choferId,
              'camion_id': e.camionId,
              'cantidad': paradas(e.choferId).length,
              'criterio': efectivo(e.choferId).name,
              'manual': solo != null || manuales.isNotEmpty,
              'punto_ids': <int>[for (final p in paradas(e.choferId)) p.id],
              ...trayecto(e.choferId).toJson(),
            },
        ],
      };

  EstadoReparto copiar({
    bool? editadas,
    Map<int, List<PuntoPropuesto>>? puntos,
    List<PuntoPropuesto>? sinAsignar,
    Map<String, EstimacionRuta>? calles,
  }) => EstadoReparto(
    elegidos: elegidos,
    editadas: editadas ?? this.editadas,
    puntos: puntos ?? this.puntos,
    sinAsignar: sinAsignar ?? this.sinAsignar,
    calles: calles ?? this.calles,
    general: general,
    propios: propios,
    datos: datos,
    criterio: criterio,
    criterios: criterios,
    manuales: manuales,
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
        // Cambiaron los puntos: se reparte de nuevo sin perder las cantidades
        // que haya puesto el usuario.
        if (next.hasValue && !next.isLoading) {
          final maximo = next.value!.puntos.length;
          final elegidos = state.elegidos.take(maximo).toList();
          if (state.editadas) {
            _repartir(elegidos, cantidades: _cantidades(elegidos));
          } else {
            _repartir(elegidos);
          }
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
      ], manuales: const <int>{});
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
    ], manuales: const <int>{});
  }

  /// Fija los puntos de un chofer, que vuelve a elegirse por su criterio; los
  /// demás conservan su cantidad.
  void cantidad(int choferId, int cantidad) {
    final maximo = state.maximo(choferId, _disponibles.length);
    if (maximo < 1) {
      return;
    }
    final nueva = cantidad.clamp(1, maximo);
    if (nueva == state.de(choferId).length) {
      return;
    }
    _repartir(
      state.elegidos,
      cantidades: <int, int>{..._cantidades(state.elegidos), choferId: nueva},
      manuales: <int>{...state.manuales}..remove(choferId),
    );
  }

  /// Vuelve al reparto automático de todos los puntos.
  void repartirIguales() => _repartir(state.elegidos, manuales: const <int>{});

  /// Origen y destino para todos; reparte y calcula de nuevo.
  void general(Trayecto trayecto) => _repartir(
    state.elegidos,
    cantidades: _cantidadesEditadas,
    general: trayecto,
  );

  /// Personaliza el trayecto de un chofer (null: vuelve al de todos).
  void personalizar(int choferId, Trayecto? trayecto) {
    final propios = <int, Trayecto>{...state.propios}..remove(choferId);
    if (trayecto != null && trayecto.clave != state.general.clave) {
      propios[choferId] = trayecto;
    }
    _repartir(
      state.elegidos,
      cantidades: _cantidadesEditadas,
      propios: propios,
    );
  }

  /// Criterio para todos: reemplaza los propios y lo asignado a mano.
  void criterioGeneral(Criterio criterio) => _repartir(
    state.elegidos,
    cantidades: _cantidadesEditadas,
    criterio: criterio,
    criterios: const <int, Criterio>{},
    manuales: const <int>{},
  );

  /// Criterio propio de un chofer (null: vuelve al de todos).
  void criterioChofer(int choferId, Criterio? criterio) {
    final criterios = <int, Criterio>{...state.criterios}..remove(choferId);
    if (criterio != null && criterio != state.criterio) {
      criterios[choferId] = criterio;
    }
    _repartir(
      state.elegidos,
      cantidades: _cantidadesEditadas,
      criterios: criterios,
      manuales: <int>{...state.manuales}..remove(choferId),
    );
  }

  /// Asigna el punto al chofer [destino] (null: queda sin asignar). Solo
  /// cambian las dos rutas afectadas, que quedan como asignadas a mano.
  void asignar(PuntoPropuesto punto, int? destino) {
    final origen = state.elegidos
        .where((e) => state.de(e.choferId).any((p) => p.id == punto.id))
        .firstOrNull
        ?.choferId;
    if (origen == destino) {
      return;
    }
    final puntos = <int, List<PuntoPropuesto>>{
      for (final e in state.elegidos)
        e.choferId: <PuntoPropuesto>[
          for (final p in state.de(e.choferId))
            if (p.id != punto.id) p,
        ],
    };
    if (destino != null) {
      puntos[destino] = <PuntoPropuesto>[...puntos[destino]!, punto];
    }
    for (final id in <int>[?origen, ?destino]) {
      puntos[id] = ordenarVisita(
        puntos[id]!,
        state.origenConocido(id) ?? plantaTerranova,
      );
    }
    final manuales = <int>{...state.manuales, ?origen, ?destino};
    state = EstadoReparto(
      elegidos: state.elegidos,
      editadas: true,
      puntos: puntos,
      sinAsignar: <PuntoPropuesto>[
        for (final p in state.sinAsignar)
          if (p.id != punto.id) p,
        if (destino == null) punto,
      ],
      calles: state.calles,
      general: state.general,
      propios: state.propios,
      datos: state.datos,
      criterio: state.criterio,
      criterios: state.criterios,
      manuales: manuales,
    );
    _programarCalculo();
  }

  Map<int, int> _cantidades(List<ChoferElegido> elegidos) => <int, int>{
    for (final e in elegidos) e.choferId: state.de(e.choferId).length,
  };

  Map<int, int>? get _cantidadesEditadas =>
      state.editadas ? _cantidades(state.elegidos) : null;

  /// Sin [cantidades] reparte en partes iguales. Lo asignado a mano se
  /// conserva (mientras siga disponible) y el resto se elige por criterio.
  void _repartir(
    List<ChoferElegido> elegidos, {
    Map<int, int>? cantidades,
    Trayecto? general,
    Map<int, Trayecto>? propios,
    Criterio? criterio,
    Map<int, Criterio>? criterios,
    Set<int>? manuales,
  }) {
    final fijos = <int>{
      for (final e in elegidos)
        if ((manuales ?? state.manuales).contains(e.choferId)) e.choferId,
    };
    final base = EstadoReparto(
      elegidos: elegidos,
      editadas: cantidades != null || fijos.isNotEmpty,
      calles: state.calles,
      general: general ?? state.general,
      propios: propios ?? state.propios,
      datos: ref.read(puntosParaRepartirProvider(fecha)).value,
      criterio: criterio ?? state.criterio,
      criterios: criterios ?? state.criterios,
      manuales: fijos,
    );
    final porId = <int, PuntoPropuesto>{for (final p in _disponibles) p.id: p};
    final aMano = <int, List<PuntoPropuesto>>{
      for (final id in fijos)
        id: <PuntoPropuesto>[for (final p in state.de(id)) ?porId.remove(p.id)],
    };
    final libres = porId.values.toList();
    final autos = <ChoferElegido>[
      for (final e in elegidos)
        if (!fijos.contains(e.choferId)) e,
    ];
    final cupos = cantidades == null
        ? partesIguales(libres.length, autos.length)
        : cantidadesQueCaben(<int>[
            for (final e in autos) cantidades[e.choferId] ?? 0,
          ], libres.length);
    final grupos = repartirPorCriterio(
      libres,
      cupos,
      origenes: <GeoPunto?>[
        for (final e in autos) base.origenConocido(e.choferId),
      ],
      referencias: <GeoPunto?>[
        for (final e in autos)
          base.efectivo(e.choferId) == Criterio.cercanos
              ? base.referencia(e.choferId)
              : null,
      ],
    );
    state = base.copiar(
      puntos: <int, List<PuntoPropuesto>>{
        ...aMano,
        for (var i = 0; i < autos.length; i++)
          autos[i].choferId: grupos.rutas[i],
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

/// Recorridos por calles ya recibidos para la vista previa de una sola ruta.
final vistaRutaProvider = NotifierProvider.autoDispose
    .family<VistaRutaNotifier, Map<String, EstimacionRuta>, String>(
      VistaRutaNotifier.new,
    );

class VistaRutaNotifier extends Notifier<Map<String, EstimacionRuta>> {
  VistaRutaNotifier(this.fecha);

  final String fecha;
  Timer? _espera;
  String? _pendiente;

  @override
  Map<String, EstimacionRuta> build() {
    ref.onDispose(() => _espera?.cancel());
    return const <String, EstimacionRuta>{};
  }

  /// Pide, tras una breve espera, el recorrido de [ruta] identificado por
  /// [clave]; no repite lo ya calculado ni cambia el estado al llamarse.
  void pedir(String? clave, Map<String, Object?> ruta) {
    if (clave == _pendiente) {
      return;
    }
    _espera?.cancel();
    _pendiente = clave;
    if (clave == null || state.containsKey(clave)) {
      return;
    }
    _espera = Timer(
      RepartoNotifier.esperaCalculo,
      () => unawaited(_calcular(clave, ruta)),
    );
  }

  Future<void> _calcular(String clave, Map<String, Object?> ruta) async {
    try {
      final json = await ref
          .read(apiClientProvider)
          .send(
            'POST',
            '/rutas/multiples/previsualizar',
            body: <String, Object?>{
              'fecha_programada': fecha,
              'rutas': <Object?>[ruta],
            },
          );
      if (ref.mounted) {
        if (json case {
          'data': {'rutas': [final Map<String, dynamic> r, ...]},
        }) {
          state = <String, EstimacionRuta>{
            ...state,
            clave: EstimacionRuta.fromJson(r),
          };
        }
      }
    } on ApiException catch (e) {
      // Sin cálculo queda la estimación local; al generar se revalida.
      if (ref.mounted && e.statusCode == 409) {
        ref.invalidate(puntosParaRepartirProvider(fecha));
      }
    }
  }
}
