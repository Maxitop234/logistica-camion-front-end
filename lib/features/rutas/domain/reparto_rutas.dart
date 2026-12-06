import 'dart:math' as math;

import '../../camiones/domain/camion.dart';
import '../../choferes/domain/chofer.dart';
import 'planta.dart';
import 'ruta_activa.dart';

/// Punto que se puede repartir entre choferes: Alto o Lleno con medición
/// vigente, o sin medición cuyo sector recolecta ese día (ADR-0013).
class PuntoPropuesto {
  const PuntoPropuesto({
    required this.id,
    required this.nombre,
    required this.posicion,
    required this.porcentaje,
    required this.lleno,
    this.lectura,
    this.porCalendario = false,
  });

  factory PuntoPropuesto.fromJson(Map<String, dynamic> json) => PuntoPropuesto(
    id: json['id'] as int,
    nombre: json['nombre'] as String? ?? '',
    posicion: GeoPunto(
      (json['latitud'] as num).toDouble(),
      (json['longitud'] as num).toDouble(),
    ),
    porcentaje: json['motivo'] == 'calendario'
        ? 0
        : (json['porcentaje_llenado'] as num?)?.toInt() ?? 0,
    lleno: json['motivo'] != 'calendario' && json['estado_llenado'] == 'lleno',
    lectura: DateTime.tryParse(json['lectura_en'] as String? ?? ''),
    porCalendario: json['motivo'] == 'calendario',
  );

  final int id;
  final String nombre;
  final GeoPunto posicion;
  final int porcentaje;
  final bool lleno;

  /// Entra por el calendario de su sector, sin medición vigente.
  final bool porCalendario;

  /// Cuándo se leyó el nivel.
  final DateTime? lectura;
}

/// Con qué regla se eligen los puntos de una ruta.
enum Criterio {
  llenos('Más llenos'),
  cercanos('Más cercanos al chofer');

  const Criterio(this.etiqueta);

  final String etiqueta;
}

/// Punto que no se puede agregar a una ruta, con el motivo.
class PuntoNoDisponible {
  const PuntoNoDisponible({
    required this.id,
    required this.nombre,
    required this.posicion,
    required this.motivo,
  });

  factory PuntoNoDisponible.fromJson(Map<String, dynamic> json) =>
      PuntoNoDisponible(
        id: json['id'] as int,
        nombre: json['nombre'] as String? ?? '',
        posicion: GeoPunto(
          (json['latitud'] as num).toDouble(),
          (json['longitud'] as num).toDouble(),
        ),
        motivo: json['motivo'] as String? ?? 'No está disponible',
      );

  final int id;
  final String nombre;
  final GeoPunto posicion;
  final String motivo;
}

/// Última posición que se le conoce a un chofer.
class PosicionConocida {
  const PosicionConocida(this.posicion, this.capturada);

  final GeoPunto posicion;
  final DateTime? capturada;
}

/// Aviso cuando el chofer no tiene ninguna posición y el origen es su GPS.
const String sinUbicacion =
    'Este chofer no tiene ubicación; elige el origen en el mapa';

/// «hace 5 min», «hace 3 h» o «hace 2 días».
String hace(DateTime momento, DateTime ahora) {
  final d = ahora.difference(momento);
  if (d.inMinutes < 60) {
    return 'hace ${math.max(1, d.inMinutes)} min';
  }
  if (d.inHours < 48) {
    return 'hace ${d.inHours} h';
  }
  return 'hace ${d.inDays} días';
}

/// Cifras y puntos de `/rutas/multiples/disponibles` para una fecha.
class PuntosParaRepartir {
  const PuntosParaRepartir({
    required this.activos,
    required this.alto,
    required this.lleno,
    required this.enOtraRuta,
    required this.puntos,
    this.sinMedicionPorCalendario = 0,
    this.origenesGps = const <int, GeoPunto>{},
    this.ultimas = const <int, PosicionConocida>{},
    this.noDisponibles = const <PuntoNoDisponible>[],
  });

  factory PuntosParaRepartir.fromJson(Map<String, dynamic> json) =>
      PuntosParaRepartir(
        activos: json['activos'] as int,
        alto: json['alto'] as int,
        lleno: json['lleno'] as int,
        enOtraRuta: json['en_otra_ruta'] as int,
        sinMedicionPorCalendario:
            (json['sin_medicion_por_calendario'] as num?)?.toInt() ?? 0,
        puntos: <PuntoPropuesto>[
          for (final Object? p in json['puntos'] as List<dynamic>)
            PuntoPropuesto.fromJson(p! as Map<String, dynamic>),
        ],
        origenesGps: <int, GeoPunto>{
          for (final Object? o
              in json['origenes_gps'] as List<dynamic>? ?? <dynamic>[])
            if (o case {
              'chofer_id': final int id,
              'latitud': final num lat,
              'longitud': final num lng,
            })
              id: GeoPunto(lat.toDouble(), lng.toDouble()),
        },
        ultimas: <int, PosicionConocida>{
          for (final Object? o
              in json['ultimas_posiciones'] as List<dynamic>? ?? <dynamic>[])
            if (o case {
              'chofer_id': final int id,
              'latitud': final num lat,
              'longitud': final num lng,
              'capturado_en': final Object? en,
            })
              id: PosicionConocida(
                GeoPunto(lat.toDouble(), lng.toDouble()),
                en is String ? DateTime.tryParse(en) : null,
              ),
        },
        noDisponibles: <PuntoNoDisponible>[
          for (final Object? p
              in json['no_disponibles'] as List<dynamic>? ?? <dynamic>[])
            PuntoNoDisponible.fromJson(p! as Map<String, dynamic>),
        ],
      );

  final int activos;
  final int alto;
  final int lleno;
  final int enOtraRuta;

  /// Puntos sin medición que entran porque su sector recolecta ese día.
  final int sinMedicionPorCalendario;
  final List<PuntoPropuesto> puntos;

  /// Choferes con una posición GPS reciente.
  final Map<int, GeoPunto> origenesGps;

  /// Última posición de cada chofer, sea o no reciente.
  final Map<int, PosicionConocida> ultimas;
  final List<PuntoNoDisponible> noDisponibles;

  /// Desde dónde se mide la cercanía: el origen elegido en el mapa o la
  /// posición reciente o última conocida del chofer. Null si no hay ninguna.
  GeoPunto? referencia(int? choferId, GeoPunto? origen) =>
      origen ?? origenesGps[choferId] ?? ultimas[choferId]?.posicion;

  /// Qué conviene saber sobre la referencia del chofer.
  String? avisoReferencia(
    int? choferId,
    GeoPunto? origen,
    Criterio elegido,
    DateTime ahora,
  ) {
    if (choferId == null || origen != null) {
      return null;
    }
    if (referencia(choferId, null) == null) {
      return sinUbicacion;
    }
    final ultima = ultimas[choferId]?.capturada;
    if (elegido != Criterio.cercanos || origenesGps.containsKey(choferId)) {
      return null;
    }
    return 'Cercanía calculada desde la última posición conocida'
        '${ultima == null ? '' : ' (${hace(ultima, ahora)})'}';
  }
}

/// Por qué un camión (con su chofer) no puede entrar en el reparto.
String? motivoCamionNoElegible(
  Camion camion,
  List<Chofer> choferes,
  List<Camion> camiones,
) {
  final chofer = choferes.where((c) => c.id == camion.choferId).firstOrNull;
  if (camion.rutaActiva case final RutaQueOcupa r) {
    return 'Tiene ${r.descripcion}';
  }
  if (camion.estadoOperativo != 'disponible') {
    final estado = estadosOperativos[camion.estadoOperativo];
    return 'Figura ${(estado ?? camion.estadoOperativo).toLowerCase()}';
  }
  if (chofer == null) {
    return 'Sin chofer asignado';
  }
  if (chofer.camionId != camion.id) {
    return 'Su chofer figura con otro camión';
  }
  return motivoNoElegible(chofer, camiones);
}

/// Por qué un chofer no puede entrar en el reparto (null si puede).
String? motivoNoElegible(Chofer chofer, List<Camion> camiones) {
  if (!chofer.isActive) {
    return 'Cuenta desactivada';
  }
  if (chofer.rutaActiva case final RutaQueOcupa r) {
    return 'Tiene ${r.descripcion}';
  }
  if (!chofer.disponible) {
    return 'No está disponible';
  }
  final camion = camiones.where((c) => c.id == chofer.camionId).firstOrNull;
  if (camion == null) {
    return 'Sin camión asignado';
  }
  if (camion.rutaActiva case final RutaQueOcupa r) {
    return 'Su camión ${camion.patente} tiene ${r.descripcion}';
  }
  if (camion.estadoOperativo != 'disponible') {
    final estado = estadosOperativos[camion.estadoOperativo];
    return 'Su camión ${camion.patente} figura '
        '${(estado ?? camion.estadoOperativo).toLowerCase()}';
  }
  return null;
}

/// Los más llenos primero: Lleno antes que Alto, dentro del mismo nivel el
/// mayor porcentaje y, en empate, la lectura más antigua; los que entran por
/// calendario (sin medición) van al final. El servidor aplica la misma regla.
List<PuntoPropuesto> porPrioridad(Iterable<PuntoPropuesto> puntos) =>
    <PuntoPropuesto>[...puntos]..sort((a, b) {
      int rango(PuntoPropuesto p) => p.porCalendario ? 2 : (p.lleno ? 0 : 1);
      if (rango(a) != rango(b)) {
        return rango(a).compareTo(rango(b));
      }
      final porcentaje = b.porcentaje.compareTo(a.porcentaje);
      if (porcentaje != 0) {
        return porcentaje;
      }
      final lectura = (a.lectura?.millisecondsSinceEpoch ?? 0).compareTo(
        b.lectura?.millisecondsSinceEpoch ?? 0,
      );
      return lectura != 0 ? lectura : a.id.compareTo(b.id);
    });

/// Los más cercanos a [referencia] en línea recta y, en empate, los más
/// llenos. El servidor aplica la misma regla.
List<PuntoPropuesto> porCercania(
  Iterable<PuntoPropuesto> puntos,
  GeoPunto referencia,
) {
  final orden = porPrioridad(puntos);
  final lugar = <int, int>{
    for (var i = 0; i < orden.length; i++) orden[i].id: i,
  };
  return orden..sort((a, b) {
    final c = _km(
      referencia,
      a.posicion,
    ).compareTo(_km(referencia, b.posicion));
    return c != 0 ? c : lugar[a.id]!.compareTo(lugar[b.id]!);
  });
}

/// Reparte según el criterio de cada chofer. Quien tiene [referencias] elige
/// por cercanía: por turnos, en orden, cada uno toma su punto libre más
/// cercano. Con lo que queda, los demás (referencia null) reciben los más
/// llenos repartidos como en [repartir].
Grupos repartirPorCriterio(
  List<PuntoPropuesto> puntos,
  List<int> cupos, {
  required List<GeoPunto?> origenes,
  required List<GeoPunto?> referencias,
}) {
  final libres = <PuntoPropuesto>[...puntos];
  final rutas = List<List<PuntoPropuesto>>.generate(
    cupos.length,
    (_) => <PuntoPropuesto>[],
  );
  var tomo = true;
  while (tomo) {
    tomo = false;
    for (var i = 0; i < cupos.length; i++) {
      final referencia = referencias[i];
      if (referencia == null || rutas[i].length >= cupos[i] || libres.isEmpty) {
        continue;
      }
      final cercano = porCercania(libres, referencia).first;
      libres.remove(cercano);
      rutas[i].add(cercano);
      tomo = true;
    }
  }
  final porLlenado = <int>[
    for (var i = 0; i < cupos.length; i++)
      if (referencias[i] == null) i,
  ];
  final grupos = repartir(
    libres,
    <int>[for (final i in porLlenado) cupos[i]],
    origenes: <GeoPunto?>[for (final i in porLlenado) origenes[i]],
  );
  for (var n = 0; n < porLlenado.length; n++) {
    rutas[porLlenado[n]] = grupos.rutas[n];
  }
  for (var i = 0; i < cupos.length; i++) {
    if (referencias[i] case final GeoPunto referencia) {
      rutas[i] = ordenarVisita(rutas[i], origenes[i] ?? referencia);
    }
  }
  return (rutas: rutas, sinAsignar: grupos.sinAsignar);
}

/// [total] puntos en [choferes] partes iguales; los primeros reciben el resto.
List<int> partesIguales(int total, int choferes) => <int>[
  for (var i = 0; i < choferes; i++)
    total ~/ choferes + (i < total % choferes ? 1 : 0),
];

/// Las cantidades pedidas sin superar [total]: se recorta de la mayor.
List<int> cantidadesQueCaben(List<int> pedidas, int total) {
  final cantidades = <int>[...pedidas];
  var sobra = cantidades.fold(0, (s, n) => s + n) - total;
  while (sobra > 0) {
    cantidades[cantidades.indexOf(cantidades.reduce(math.max))]--;
    sobra--;
  }
  return cantidades;
}

/// Puntos de cada chofer y los que quedaron sin asignar.
typedef Grupos = ({
  List<List<PuntoPropuesto>> rutas,
  List<PuntoPropuesto> sinAsignar,
});

/// Toma los puntos más llenos (tantos como sume [cupos]) y los reparte por
/// cercanía, cada chofer con exactamente su cupo y ya en orden de visita.
/// [origenes] (uno por chofer, null si no se conoce) acerca cada zona a quien
/// parte cerca de ella.
Grupos repartir(
  List<PuntoPropuesto> puntos,
  List<int> cupos, {
  List<GeoPunto?> origenes = const <GeoPunto?>[],
}) {
  final ordenados = porPrioridad(puntos);
  final caben = math.min(ordenados.length, cupos.fold(0, (s, n) => s + n));
  GeoPunto? origen(int i) => i < origenes.length ? origenes[i] : null;
  final zonas = _zonas(ordenados.sublist(0, caben), <GeoPunto?>[
    for (var i = 0; i < cupos.length; i++) origen(i),
  ], cupos);
  return (
    rutas: <List<PuntoPropuesto>>[
      for (var i = 0; i < zonas.length; i++)
        ordenarVisita(zonas[i], origen(i) ?? plantaTerranova),
    ],
    sinAsignar: ordenados.sublist(caben),
  );
}

double _km(GeoPunto a, GeoPunto b) => distanciaKm(a, b);

GeoPunto _centro(List<PuntoPropuesto> g) => GeoPunto(
  g.fold(0.0, (s, p) => s + p.posicion.latitud) / g.length,
  g.fold(0.0, (s, p) => s + p.posicion.longitud) / g.length,
);

/// Agrupamiento por cercanía con cupos exactos (k-medias balanceado). La zona
/// de un chofer con origen conocido parte en él y se mantiene cerca.
List<List<PuntoPropuesto>> _zonas(
  List<PuntoPropuesto> puntos,
  List<GeoPunto?> origenes,
  List<int> cupos,
) {
  final k = origenes.length;
  final sinOrigenes = origenes.every((GeoPunto? o) => o == null);
  if (puntos.isEmpty) {
    return <List<PuntoPropuesto>>[
      for (var i = 0; i < k; i++) <PuntoPropuesto>[],
    ];
  }
  // Centros iniciales: los orígenes y, para el resto, lo más separado posible.
  final fijos = <GeoPunto>[...origenes.nonNulls];
  if (fijos.isEmpty) {
    fijos.add(puntos.first.posicion);
  }
  var sobrantes = sinOrigenes ? 1 : 0;
  final centros = <GeoPunto>[];
  for (var i = 0; i < k; i++) {
    final origen = origenes[i];
    if (origen != null) {
      centros.add(origen);
      continue;
    }
    if (sobrantes > 0) {
      sobrantes--;
      centros.add(fijos.first);
      continue;
    }
    var mejor = puntos.first.posicion;
    var mayor = -1.0;
    for (final p in puntos) {
      final cerca = fijos.map((c) => _km(p.posicion, c)).reduce(math.min);
      if (cerca > mayor) {
        mayor = cerca;
        mejor = p.posicion;
      }
    }
    fijos.add(mejor);
    centros.add(mejor);
  }

  var grupos = <List<PuntoPropuesto>>[];
  for (var vuelta = 0; vuelta < 12; vuelta++) {
    grupos = List<List<PuntoPropuesto>>.generate(k, (_) => <PuntoPropuesto>[]);
    // Primero los que más pierden si no entran en su zona más cercana.
    double urgencia(PuntoPropuesto p) {
      final d = <double>[for (final c in centros) _km(p.posicion, c)]..sort();
      return d.length > 1 ? d[1] - d[0] : 0;
    }

    final pendientes = <PuntoPropuesto>[...puntos]
      ..sort((a, b) {
        final c = urgencia(b).compareTo(urgencia(a));
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    for (final p in pendientes) {
      final zonas = List<int>.generate(k, (i) => i)
        ..sort(
          (a, b) => _km(
            p.posicion,
            centros[a],
          ).compareTo(_km(p.posicion, centros[b])),
        );
      for (final z in zonas) {
        if (grupos[z].length < cupos[z]) {
          grupos[z].add(p);
          break;
        }
      }
    }
    for (var z = 0; z < k; z++) {
      if (grupos[z].isNotEmpty) {
        final centro = _centro(grupos[z]);
        final origen = origenes[z];
        centros[z] = origen == null
            ? centro
            : GeoPunto(
                (centro.latitud + origen.latitud) / 2,
                (centro.longitud + origen.longitud) / 2,
              );
      }
    }
  }
  return grupos;
}

/// Orden de visita aproximado: siempre el más cercano, desde la planta.
List<PuntoPropuesto> ordenarVisita(
  List<PuntoPropuesto> puntos, [
  GeoPunto origen = plantaTerranova,
]) {
  final restantes = <PuntoPropuesto>[...puntos];
  final orden = <PuntoPropuesto>[];
  var actual = origen;
  while (restantes.isNotEmpty) {
    var mejor = restantes.first;
    for (final p in restantes) {
      if (_km(actual, p.posicion) < _km(actual, mejor.posicion)) {
        mejor = p;
      }
    }
    restantes.remove(mejor);
    orden.add(mejor);
    actual = mejor.posicion;
  }
  return orden;
}

/// Distancia, duración y (si vino del servidor) recorrido de una ruta.
class EstimacionRuta {
  const EstimacionRuta({
    required this.km,
    required this.minutos,
    this.puntoIds,
    this.polilinea,
    this.pendiente = false,
  });

  /// Aproximación inmediata, igual al respaldo del servidor: líneas rectas
  /// ajustadas por calles, 28 km/h y 4 minutos por parada.
  factory EstimacionRuta.local(
    List<PuntoPropuesto> orden, {
    GeoPunto origen = plantaTerranova,
    GeoPunto destino = plantaTerranova,
  }) {
    if (orden.isEmpty) {
      return const EstimacionRuta(km: 0, minutos: 0);
    }
    var km = 0.0;
    var actual = origen;
    for (final p in orden) {
      km += _km(actual, p.posicion);
      actual = p.posicion;
    }
    km = (km + _km(actual, destino)) * 1.25;
    return EstimacionRuta(
      km: km,
      minutos: (km / 28 * 60).round() + orden.length * 4,
    );
  }

  factory EstimacionRuta.fromJson(Map<String, dynamic> json) => EstimacionRuta(
    km: (json['distancia_km'] as num?)?.toDouble() ?? 0,
    minutos: (json['duracion_min'] as num?)?.toInt() ?? 0,
    puntoIds: (json['punto_ids'] as List<dynamic>).cast<int>(),
    polilinea: json['encoded_polyline'] as String?,
    pendiente: json['pendiente_ubicacion'] == true,
  );

  final double km;
  final int minutos;

  /// Orden de visita calculado por el servidor.
  final List<int>? puntoIds;
  final String? polilinea;

  /// Se calculará cuando se conozca el GPS del chofer.
  final bool pendiente;
}

/// Impedimentos para confirmar; vacío si todo es válido. Que queden puntos sin
/// asignar no impide crear.
List<String> impedimentos({
  required int disponibles,
  required Map<String, int> porChofer,
}) => <String>[
  if (disponibles == 0)
    'No hay puntos Alto ni Lleno disponibles para esta fecha.'
  else if (porChofer.isEmpty)
    'Elige al menos un chofer.'
  else
    for (final MapEntry<String, int> e in porChofer.entries)
      if (e.value == 0) '${e.key} no tiene puntos: asígnale uno o desmárcalo.',
];

/// Aviso (no bloquea) si algún chofer tiene 2 o más puntos más que otro.
String? avisoDesbalance(Map<String, int> porChofer) {
  if (porChofer.length < 2) {
    return null;
  }
  final orden = porChofer.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  if (orden.first.value - orden.last.value <= 1) {
    return null;
  }
  return 'Reparto desbalanceado: ${orden.first.key} tiene '
      '${orden.first.value} puntos y ${orden.last.key} ${orden.last.value}.';
}
