import 'dart:async';
import 'dart:math' as math;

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

/// Un chofer elegido y su camión.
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
    this.datos,
    this.elegidos = const <ChoferElegido>[],
    this.modo = ModoPuntos.automatico,
    this.criterio = Criterio.cercanos,
    this.cantidad,
    this.cantidades = const <int, int>{},
    this.priorizarLleno = true,
    this.marcados = const <int>{},
    this.quitados = const <int>{},
    this.puntos = const <int, List<PuntoPropuesto>>{},
    this.calles = const <String, EstimacionRuta>{},
    this.calculando = false,
    this.general = const Trayecto(),
    this.propios = const <int, Trayecto>{},
  });

  /// Últimos datos recibidos de la fecha.
  final PuntosParaRepartir? datos;
  final List<ChoferElegido> elegidos;
  final ModoPuntos modo;
  final Criterio criterio;

  /// Puntos por chofer escritos por el administrador; null usa los sugeridos.
  final int? cantidad;

  /// Choferes con una cantidad propia.
  final Map<int, int> cantidades;
  final bool priorizarLleno;

  /// Puntos marcados en la selección manual.
  final Set<int> marcados;

  /// Quitados a mano: «Completar» no los vuelve a traer.
  final Set<int> quitados;

  /// Chofer → puntos, en el orden en que se le asignaron.
  final Map<int, List<PuntoPropuesto>> puntos;

  /// Cálculos por calles ya recibidos, por chofer, trayecto y puntos.
  final Map<String, EstimacionRuta> calles;
  final bool calculando;

  /// Origen y destino «para todos».
  final Trayecto general;

  /// Choferes con origen o destino personalizado.
  final Map<int, Trayecto> propios;

  List<PuntoPropuesto> get disponibles =>
      datos?.puntos ?? const <PuntoPropuesto>[];
  int get maximo => datos?.maxParadas ?? maxParadasPorRuta;
  int get cantidadGeneral => cantidad ?? datos?.paradasSugeridas ?? 30;
  int cantidadDe(int choferId) =>
      math.min(cantidades[choferId] ?? cantidadGeneral, maximo);

  Trayecto trayecto(int choferId) => propios[choferId] ?? general;

  /// Desde dónde parte el chofer; null si aún no se conoce su GPS.
  GeoPunto? origenConocido(int choferId) =>
      trayecto(choferId).origen ?? datos?.origenesGps[choferId];

  /// En automático y sin origen, los puntos se eligen al llegar su GPS.
  bool esperaSeleccion(int choferId) =>
      modo == ModoPuntos.automatico && origenConocido(choferId) == null;

  List<PuntoPropuesto> de(int choferId) =>
      puntos[choferId] ?? const <PuntoPropuesto>[];

  Set<int> get asignados => <int>{
    for (final lista in puntos.values)
      for (final p in lista) p.id,
  };

  List<PuntoPropuesto> get sinAsignar {
    final ya = asignados;
    return <PuntoPropuesto>[
      for (final p in disponibles)
        if (!ya.contains(p.id)) p,
    ];
  }

  /// Puntos que se pueden agregar al chofer con «Completar hasta N».
  int faltantes(int choferId) {
    if (modo != ModoPuntos.automatico || origenConocido(choferId) == null) {
      return 0;
    }
    final libres = sinAsignar.where((p) => !quitados.contains(p.id)).length;
    return math.max(
      0,
      math.min(cantidadDe(choferId) - de(choferId).length, libres),
    );
  }

  String clave(int choferId) =>
      '$choferId:${trayecto(choferId).clave}:'
      '${(<int>[for (final p in de(choferId)) p.id]..sort()).join(',')}';

  /// Si al chofer se le puede pedir el recorrido por calles.
  bool calculable(int choferId) =>
      de(choferId).isNotEmpty &&
      de(choferId).length <= maximo &&
      origenConocido(choferId) != null;

  EstimacionRuta estimacion(int choferId) {
    if (calles[clave(choferId)] case final EstimacionRuta calculada) {
      return calculada;
    }
    final origen = origenConocido(choferId);
    return origen == null
        ? const EstimacionRuta(km: 0, minutos: 0, pendiente: true)
        : EstimacionRuta.local(
            ordenarVisita(de(choferId), origen),
            origen: origen,
            destino: trayecto(choferId).destino ?? plantaTerranova,
          );
  }

  /// Puntos del chofer en orden de visita: el del servidor si ya llegó.
  List<PuntoPropuesto> paradas(int choferId) {
    final orden = estimacion(choferId).puntoIds;
    if (orden == null || orden.isEmpty) {
      final origen = origenConocido(choferId);
      return origen == null
          ? de(choferId)
          : ordenarVisita(de(choferId), origen);
    }
    final porId = <int, PuntoPropuesto>{for (final p in de(choferId)) p.id: p};
    return <PuntoPropuesto>[for (final int id in orden) ?porId[id]];
  }

  Map<String, int> get porChofer => <String, int>{
    for (final e in elegidos)
      if (!esperaSeleccion(e.choferId)) e.nombre: de(e.choferId).length,
  };

  /// Por qué no se puede confirmar; vacío si todo es válido.
  List<String> get impedimentos {
    if (elegidos.isEmpty) {
      return const <String>['Elige al menos un chofer.'];
    }
    final todosEsperan = elegidos.every((e) => esperaSeleccion(e.choferId));
    if (disponibles.isEmpty && !todosEsperan) {
      return const <String>[
        'No hay puntos Alto ni Lleno disponibles para esta fecha.',
      ];
    }
    if (modo == ModoPuntos.manual && marcados.isEmpty) {
      return const <String>['Marca al menos un punto para recolectar.'];
    }
    return <String>[
      for (final e in elegidos)
        if (!esperaSeleccion(e.choferId))
          if (de(e.choferId).isEmpty)
            '${e.nombre} no tiene puntos: asígnale uno o desmárcalo.'
          else if (de(e.choferId).length > maximo)
            '${e.nombre} tiene ${de(e.choferId).length} paradas y el máximo '
                'por ruta es $maximo: quita puntos o elige más choferes.',
    ];
  }

  Map<String, Object?> cuerpo(String fecha, [Iterable<ChoferElegido>? solo]) =>
      <String, Object?>{
        'fecha_programada': fecha,
        'rutas': <Map<String, Object?>>[
          for (final e in solo ?? elegidos)
            <String, Object?>{
              'chofer_id': e.choferId,
              'camion_id': e.camionId,
              if (esperaSeleccion(e.choferId))
                'seleccion': <String, Object?>{
                  'criterio': criterio.api,
                  'cantidad': cantidadDe(e.choferId),
                  'priorizar_lleno': priorizarLleno,
                }
              else
                'punto_ids': <int>[for (final p in paradas(e.choferId)) p.id],
              ...trayecto(e.choferId).toJson(),
            },
        ],
      };

  EstadoReparto copiar({
    PuntosParaRepartir? datos,
    List<ChoferElegido>? elegidos,
    ModoPuntos? modo,
    Criterio? criterio,
    int? Function()? cantidad,
    Map<int, int>? cantidades,
    bool? priorizarLleno,
    Set<int>? marcados,
    Set<int>? quitados,
    Map<int, List<PuntoPropuesto>>? puntos,
    Map<String, EstimacionRuta>? calles,
    bool? calculando,
    Trayecto? general,
    Map<int, Trayecto>? propios,
  }) => EstadoReparto(
    datos: datos ?? this.datos,
    elegidos: elegidos ?? this.elegidos,
    modo: modo ?? this.modo,
    criterio: criterio ?? this.criterio,
    cantidad: cantidad == null ? this.cantidad : cantidad(),
    cantidades: cantidades ?? this.cantidades,
    priorizarLleno: priorizarLleno ?? this.priorizarLleno,
    marcados: marcados ?? this.marcados,
    quitados: quitados ?? this.quitados,
    puntos: puntos ?? this.puntos,
    calles: calles ?? this.calles,
    calculando: calculando ?? this.calculando,
    general: general ?? this.general,
    propios: propios ?? this.propios,
  );
}

final repartoProvider = NotifierProvider.autoDispose
    .family<RepartoNotifier, EstadoReparto, String>(RepartoNotifier.new);

/// Selecciona y reparte al instante en el panel y luego pide al servidor el
/// recorrido por calles de las rutas que cambiaron. Nada se crea hasta
/// [confirmar].
class RepartoNotifier extends Notifier<EstadoReparto> {
  RepartoNotifier(this.fecha);

  final String fecha;
  Timer? _espera;

  static const Duration esperaCalculo = Duration(milliseconds: 600);

  @override
  EstadoReparto build() {
    ref
      ..onDispose(() => _espera?.cancel())
      ..listen(puntosParaRepartirProvider(fecha), (_, next) {
        if (next.hasValue && !next.isLoading) {
          _actualizar(next.value!);
        }
      });
    return EstadoReparto(
      datos: ref.read(puntosParaRepartirProvider(fecha)).value,
    );
  }

  /// Llegaron datos nuevos: se conserva lo configurado y solo se retiran los
  /// puntos que ya no están disponibles.
  void _actualizar(PuntosParaRepartir datos) {
    final antes = state;
    final porId = <int, PuntoPropuesto>{for (final p in datos.puntos) p.id: p};
    var nuevo = antes.copiar(
      datos: datos,
      marcados: antes.marcados.where(porId.containsKey).toSet(),
    );
    nuevo = nuevo.copiar(
      puntos: <int, List<PuntoPropuesto>>{
        for (final e in antes.elegidos)
          e.choferId: nuevo.esperaSeleccion(e.choferId)
              ? <PuntoPropuesto>[]
              : <PuntoPropuesto>[
                  for (final p in antes.de(e.choferId)) ?porId[p.id],
                ],
      },
    );
    state = nuevo;
    // Quien recién tiene ubicación recibe sus puntos.
    if (antes.datos != null) {
      for (final e in antes.elegidos) {
        if (antes.esperaSeleccion(e.choferId) &&
            !state.esperaSeleccion(e.choferId)) {
          completar(e.choferId);
        }
      }
    }
    _programarCalculo();
  }

  void alternar({
    required int choferId,
    required String nombre,
    required int camionId,
    required String patente,
  }) {
    final actuales = state.elegidos;
    if (actuales.any((e) => e.choferId == choferId)) {
      _repartir(
        state.copiar(
          elegidos: <ChoferElegido>[
            for (final e in actuales)
              if (e.choferId != choferId) e,
          ],
        ),
      );
      return;
    }
    var color = 0;
    while (actuales.any((e) => e.color == color)) {
      color++;
    }
    _repartir(
      state.copiar(
        elegidos: <ChoferElegido>[
          ...actuales,
          ChoferElegido(
            choferId: choferId,
            nombre: nombre,
            camionId: camionId,
            patente: patente,
            color: color,
          ),
        ],
      ),
    );
  }

  /// Cambia la pareja de un chofer sin camión fijo (otro camión u otro
  /// chofer), conservando su lugar.
  void cambiarPareja(int choferActual, ChoferElegido nuevo) => _repartir(
    state.copiar(
      elegidos: <ChoferElegido>[
        for (final e in state.elegidos) e.choferId == choferActual ? nuevo : e,
      ],
    ),
  );

  void modo(ModoPuntos modo) => _repartir(state.copiar(modo: modo));

  void criterio(Criterio criterio) =>
      _repartir(state.copiar(criterio: criterio));

  void priorizarLleno(bool valor) =>
      _repartir(state.copiar(priorizarLleno: valor));

  void cantidad(int? cantidad) =>
      _repartir(state.copiar(cantidad: () => cantidad));

  /// Cantidad propia de un chofer (null: la general).
  void cantidadDe(int choferId, int? cantidad) {
    final cantidades = <int, int>{...state.cantidades}..remove(choferId);
    if (cantidad != null) {
      cantidades[choferId] = cantidad.clamp(1, state.maximo);
    }
    _repartir(state.copiar(cantidades: cantidades));
  }

  /// Origen y destino para todos; reparte y calcula de nuevo.
  void general(Trayecto trayecto) => _repartir(state.copiar(general: trayecto));

  /// Personaliza el trayecto de un chofer (null: vuelve al de todos).
  void personalizar(int choferId, Trayecto? trayecto) {
    final propios = <int, Trayecto>{...state.propios}..remove(choferId);
    if (trayecto != null && trayecto.clave != state.general.clave) {
      propios[choferId] = trayecto;
    }
    _repartir(state.copiar(propios: propios));
  }

  void marcar(Iterable<int> ids, {required bool marcado}) => _repartir(
    state.copiar(
      marcados: marcado
          ? <int>{...state.marcados, ...ids}
          : state.marcados.difference(ids.toSet()),
    ),
  );

  void limpiar() => _repartir(state.copiar(marcados: <int>{}));

  /// Pasa el punto al chofer [destino] sin repartir de nuevo.
  void mover(PuntoPropuesto punto, int destino) {
    final puntos = _sin(punto);
    puntos[destino] = <PuntoPropuesto>[...?puntos[destino], punto];
    _ajustar(
      state.copiar(
        puntos: puntos,
        quitados: <int>{...state.quitados}..remove(punto.id),
        marcados: state.modo == ModoPuntos.manual
            ? <int>{...state.marcados, punto.id}
            : null,
      ),
    );
  }

  /// El punto queda libre; no entra otro en su lugar.
  void quitar(PuntoPropuesto punto) => _ajustar(
    state.copiar(
      puntos: _sin(punto),
      quitados: <int>{...state.quitados, punto.id},
      marcados: <int>{...state.marcados}..remove(punto.id),
    ),
  );

  /// Rellena la ruta del chofer hasta su cantidad.
  void completar(int choferId) {
    final faltan = state.faltantes(choferId);
    if (faltan == 0) {
      return;
    }
    final actuales = state.de(choferId);
    final nuevos = seleccionar(
      <PuntoPropuesto>[
        for (final p in state.sinAsignar)
          if (!state.quitados.contains(p.id)) p,
      ],
      <Turno>[_turno(state, choferId, faltan, semilla: actuales.firstOrNull)],
      criterio: state.criterio,
      priorizarLleno: state.priorizarLleno,
    ).first;
    _ajustar(
      state.copiar(
        puntos: <int, List<PuntoPropuesto>>{
          ...state.puntos,
          choferId: <PuntoPropuesto>[...actuales, ...nuevos],
        },
      ),
    );
  }

  Map<int, List<PuntoPropuesto>> _sin(PuntoPropuesto punto) =>
      <int, List<PuntoPropuesto>>{
        for (final e in state.elegidos)
          e.choferId: <PuntoPropuesto>[
            for (final p in state.de(e.choferId))
              if (p.id != punto.id) p,
          ],
      };

  Turno _turno(
    EstadoReparto estado,
    int choferId,
    int cantidad, {
    PuntoPropuesto? semilla,
  }) => Turno(
    origen: estado.origenConocido(choferId)!,
    destino: estado.trayecto(choferId).destino ?? plantaTerranova,
    cantidad: cantidad,
    semilla: semilla,
  );

  void _ajustar(EstadoReparto nuevo) {
    state = nuevo;
    _programarCalculo();
  }

  /// Rehace la selección y el reparto desde la configuración.
  void _repartir(EstadoReparto base) {
    final puntos = <int, List<PuntoPropuesto>>{
      for (final e in base.elegidos) e.choferId: <PuntoPropuesto>[],
    };
    if (base.modo == ModoPuntos.automatico) {
      final conOrigen = <ChoferElegido>[
        for (final e in base.elegidos)
          if (base.origenConocido(e.choferId) != null) e,
      ];
      final grupos = seleccionar(
        base.disponibles,
        <Turno>[
          for (final e in conOrigen)
            _turno(base, e.choferId, base.cantidadDe(e.choferId)),
        ],
        criterio: base.criterio,
        priorizarLleno: base.priorizarLleno,
      );
      for (var i = 0; i < conOrigen.length; i++) {
        puntos[conOrigen[i].choferId] = grupos[i];
      }
    } else {
      final grupos = repartir(
        <PuntoPropuesto>[
          for (final p in base.disponibles)
            if (base.marcados.contains(p.id)) p,
        ],
        base.elegidos.length,
        origenes: <GeoPunto?>[
          for (final e in base.elegidos) base.origenConocido(e.choferId),
        ],
      );
      for (var i = 0; i < base.elegidos.length; i++) {
        puntos[base.elegidos[i].choferId] = grupos[i];
      }
    }
    _ajustar(base.copiar(puntos: puntos, quitados: <int>{}));
  }

  List<ChoferElegido> _porCalcular(EstadoReparto estado) => <ChoferElegido>[
    for (final e in estado.elegidos)
      if (estado.calculable(e.choferId) &&
          !estado.calles.containsKey(estado.clave(e.choferId)))
        e,
  ];

  void _programarCalculo() {
    _espera?.cancel();
    final hay = _porCalcular(state).isNotEmpty;
    state = state.copiar(calculando: hay);
    if (hay) {
      _espera = Timer(esperaCalculo, () => unawaited(_calcular()));
    }
  }

  Future<void> _calcular() async {
    final pedido = state;
    final faltan = _porCalcular(pedido);
    final calles = <String, EstimacionRuta>{};
    var cambio = false;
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
      final rutas = (json['data'] as Map<String, dynamic>)['rutas'];
      for (final Object? r in rutas as List<dynamic>) {
        final m = r! as Map<String, dynamic>;
        calles[pedido.clave(m['chofer_id'] as int)] = EstimacionRuta.fromJson(
          m,
        );
      }
    } on ApiException catch (e) {
      // Sin cálculo se mantiene la estimación local; al confirmar se revalida.
      cambio = e.statusCode == 409;
    }
    if (!ref.mounted) {
      return;
    }
    state = state.copiar(
      calles: <String, EstimacionRuta>{...state.calles, ...calles},
      calculando: _espera?.isActive ?? false,
    );
    if (cambio) {
      ref.invalidate(puntosParaRepartirProvider(fecha));
    }
  }

  /// Crea las rutas y devuelve sus ids. Lanza `ApiException`.
  Future<List<int>> confirmar() async {
    final Object? json;
    try {
      json = await ref
          .read(apiClientProvider)
          .send('POST', '/rutas/multiples', body: state.cuerpo(fecha));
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
    return <int>[
      if (json case {'data': final List<dynamic> data})
        for (final Object? r in data)
          if (r case {'id': final int id}) id,
    ];
  }
}
