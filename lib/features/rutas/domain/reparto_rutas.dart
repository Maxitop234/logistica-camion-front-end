import 'dart:math' as math;

import '../../camiones/domain/camion.dart';
import '../../choferes/domain/chofer.dart';
import 'planta.dart';
import 'ruta_activa.dart';

/// Punto Alto o Lleno que se puede repartir entre choferes.
class PuntoPropuesto {
  const PuntoPropuesto({
    required this.id,
    required this.nombre,
    required this.posicion,
    required this.porcentaje,
    required this.lleno,
  });

  factory PuntoPropuesto.fromJson(Map<String, dynamic> json) => PuntoPropuesto(
    id: json['id'] as int,
    nombre: json['nombre'] as String? ?? '',
    posicion: GeoPunto(
      (json['latitud'] as num).toDouble(),
      (json['longitud'] as num).toDouble(),
    ),
    porcentaje: (json['porcentaje_llenado'] as num?)?.toInt() ?? 0,
    lleno: json['estado_llenado'] == 'lleno',
  );

  final int id;
  final String nombre;
  final GeoPunto posicion;
  final int porcentaje;
  final bool lleno;
}

/// Cifras y puntos de `/rutas/multiples/disponibles` para una fecha.
class PuntosParaRepartir {
  const PuntosParaRepartir({
    required this.activos,
    required this.alto,
    required this.lleno,
    required this.enOtraRuta,
    required this.puntos,
  });

  factory PuntosParaRepartir.fromJson(Map<String, dynamic> json) =>
      PuntosParaRepartir(
        activos: json['activos'] as int,
        alto: json['alto'] as int,
        lleno: json['lleno'] as int,
        enOtraRuta: json['en_otra_ruta'] as int,
        puntos: <PuntoPropuesto>[
          for (final Object? p in json['puntos'] as List<dynamic>)
            PuntoPropuesto.fromJson(p! as Map<String, dynamic>),
        ],
      );

  final int activos;
  final int alto;
  final int lleno;
  final int enOtraRuta;
  final List<PuntoPropuesto> puntos;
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

/// Puntos de cada chofer y los que quedaron fuera por el tope.
typedef Grupos = ({
  List<List<PuntoPropuesto>> rutas,
  List<PuntoPropuesto> sinAsignar,
});

/// Reparte [puntos] entre [choferes] en partes iguales (como mucho 1 de
/// diferencia), cada grupo en una zona compacta y ya en orden de visita. Con
/// [tope] nadie supera esa cantidad y quedan fuera primero los menos llenos.
Grupos repartir(List<PuntoPropuesto> puntos, int choferes, {int? tope}) {
  if (choferes <= 0) {
    return (rutas: const <List<PuntoPropuesto>>[], sinAsignar: puntos);
  }
  final porPrioridad = <PuntoPropuesto>[...puntos]
    ..sort((a, b) {
      if (a.lleno != b.lleno) {
        return a.lleno ? -1 : 1;
      }
      final c = b.porcentaje.compareTo(a.porcentaje);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  final caben = tope == null
      ? porPrioridad.length
      : math.min(porPrioridad.length, choferes * tope);
  final elegidos = porPrioridad.sublist(0, caben);
  return (
    rutas: <List<PuntoPropuesto>>[
      for (final List<PuntoPropuesto> g in _zonas(elegidos, choferes))
        ordenarVisita(g),
    ],
    sinAsignar: porPrioridad.sublist(caben),
  );
}

double _km(GeoPunto a, GeoPunto b) => distanciaKm(a, b);

GeoPunto _centro(List<PuntoPropuesto> g) => GeoPunto(
  g.fold(0.0, (s, p) => s + p.posicion.latitud) / g.length,
  g.fold(0.0, (s, p) => s + p.posicion.longitud) / g.length,
);

/// Agrupamiento por cercanía con cupos exactos (k-medias balanceado).
List<List<PuntoPropuesto>> _zonas(List<PuntoPropuesto> puntos, int k) {
  if (puntos.length <= k) {
    return <List<PuntoPropuesto>>[
      for (var i = 0; i < k; i++)
        <PuntoPropuesto>[if (i < puntos.length) puntos[i]],
    ];
  }
  // Centros iniciales lo más separados posible.
  final centros = <GeoPunto>[puntos.first.posicion];
  while (centros.length < k) {
    var mejor = puntos.first.posicion;
    var mayor = -1.0;
    for (final p in puntos) {
      final cerca = centros.map((c) => _km(p.posicion, c)).reduce(math.min);
      if (cerca > mayor) {
        mayor = cerca;
        mejor = p.posicion;
      }
    }
    centros.add(mejor);
  }

  final base = puntos.length ~/ k;
  var grupos = <List<PuntoPropuesto>>[];
  for (var vuelta = 0; vuelta < 12; vuelta++) {
    grupos = List<List<PuntoPropuesto>>.generate(k, (_) => <PuntoPropuesto>[]);
    var extras = puntos.length % k;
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
        if (grupos[z].length < base) {
          grupos[z].add(p);
          break;
        }
        if (grupos[z].length == base && extras > 0) {
          grupos[z].add(p);
          extras--;
          break;
        }
      }
    }
    for (var z = 0; z < k; z++) {
      if (grupos[z].isNotEmpty) {
        centros[z] = _centro(grupos[z]);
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
  });

  /// Aproximación inmediata, igual al respaldo del servidor: líneas rectas
  /// ajustadas por calles, 28 km/h y 4 minutos por parada.
  factory EstimacionRuta.local(List<PuntoPropuesto> orden) {
    if (orden.isEmpty) {
      return const EstimacionRuta(km: 0, minutos: 0);
    }
    var km = 0.0;
    var actual = plantaTerranova;
    for (final p in orden) {
      km += _km(actual, p.posicion);
      actual = p.posicion;
    }
    km = (km + _km(actual, plantaTerranova)) * 1.25;
    return EstimacionRuta(
      km: km,
      minutos: (km / 28 * 60).round() + orden.length * 4,
    );
  }

  factory EstimacionRuta.fromJson(Map<String, dynamic> json) => EstimacionRuta(
    km: (json['distancia_km'] as num).toDouble(),
    minutos: (json['duracion_min'] as num).toInt(),
    puntoIds: (json['punto_ids'] as List<dynamic>).cast<int>(),
    polilinea: json['encoded_polyline'] as String?,
  );

  final double km;
  final int minutos;

  /// Orden de visita calculado por el servidor.
  final List<int>? puntoIds;
  final String? polilinea;
}

/// Texto en vivo del tope por chofer: dice si alcanza.
String textoTope({
  required int choferes,
  required int tope,
  required int puntos,
}) {
  final capacidad = choferes * tope;
  final falta = puntos - capacidad;
  return '$choferes ${choferes == 1 ? 'chofer' : 'choferes'} × $tope = '
      '$capacidad; hay $puntos ${puntos == 1 ? 'punto' : 'puntos'}: '
      '${falta > 0 ? '${falta == 1 ? 'falta' : 'faltan'} $falta por asignar' : 'alcanza'}.';
}

/// Impedimentos para confirmar; vacío si todo es válido.
List<String> impedimentos({
  required int disponibles,
  required Map<String, int> porChofer,
  required int sinAsignar,
  int? tope,
}) => <String>[
  if (disponibles == 0)
    'No hay puntos Alto ni Lleno disponibles para esta fecha.'
  else if (porChofer.isEmpty)
    'Elige al menos un chofer.'
  else ...<String>[
    if (sinAsignar > 0)
      '$sinAsignar ${sinAsignar == 1 ? 'punto queda' : 'puntos quedan'} sin '
          'asignar: sube el tope o elige más choferes.',
    for (final MapEntry<String, int> e in porChofer.entries)
      if (e.value == 0)
        '${e.key} no tiene puntos: asígnale uno o desmárcalo.'
      else if (tope != null && e.value > tope)
        '${e.key} tiene ${e.value} puntos y el tope es $tope.',
  ],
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
