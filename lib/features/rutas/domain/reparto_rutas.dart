import 'dart:math' as math;

import '../../camiones/domain/camion.dart';
import '../../choferes/domain/chofer.dart';
import 'planta.dart';
import 'ruta_activa.dart';

/// Paradas por ruta que admite el servidor de rutas, si la API no lo informa.
const int maxParadasPorRuta = 98;

/// Qué se marca para armar cada ruta: el chofer o el camión.
enum ElegirPor { chofer, camion }

/// Cómo se eligen los puntos de las rutas.
enum ModoPuntos { automatico, manual }

/// Criterio de la selección automática (`seleccion.criterio` en la API).
enum Criterio {
  cercanos('cercanos', 'Más cercanos'),
  zonaLejana('zona_lejana', 'Zona más lejana'),
  enCamino('en_camino', 'En el camino');

  const Criterio(this.api, this.etiqueta);

  final String api;
  final String etiqueta;

  static Criterio? fromApi(String? valor) =>
      values.where((c) => c.api == valor).firstOrNull;
}

/// Punto Alto o Lleno que se puede repartir entre choferes.
class PuntoPropuesto {
  const PuntoPropuesto({
    required this.id,
    required this.nombre,
    required this.posicion,
    required this.porcentaje,
    required this.lleno,
    this.sector = '',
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
    sector: json['sector'] as String? ?? '',
  );

  final int id;
  final String nombre;
  final GeoPunto posicion;
  final int porcentaje;
  final bool lleno;
  final String sector;
}

/// Cifras y puntos de `/rutas/multiples/disponibles` para una fecha.
class PuntosParaRepartir {
  const PuntosParaRepartir({
    required this.activos,
    required this.alto,
    required this.lleno,
    required this.enOtraRuta,
    required this.puntos,
    this.origenesGps = const <int, GeoPunto>{},
    this.paradasSugeridas = 30,
    this.maxParadas = maxParadasPorRuta,
  });

  factory PuntosParaRepartir.fromJson(Map<String, dynamic> json) =>
      PuntosParaRepartir(
        activos: json['activos'] as int,
        alto: json['alto'] as int,
        lleno: json['lleno'] as int,
        enOtraRuta: json['en_otra_ruta'] as int,
        paradasSugeridas: json['paradas_sugeridas'] as int? ?? 30,
        maxParadas: json['max_paradas'] as int? ?? maxParadasPorRuta,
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
      );

  final int activos;
  final int alto;
  final int lleno;
  final int enOtraRuta;
  final List<PuntoPropuesto> puntos;

  /// Choferes con una posición GPS reciente.
  final Map<int, GeoPunto> origenesGps;
  final int paradasSugeridas;
  final int maxParadas;
}

bool camionLibre(Camion c) =>
    c.estadoOperativo == 'disponible' &&
    c.rutaActiva == null &&
    c.choferId == null;

bool choferLibre(Chofer c) =>
    c.isActive && c.disponible && c.rutaActiva == null && c.camionId == null;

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
    return camion.choferId == null && choferes.any(choferLibre)
        ? null
        : 'Sin chofer asignado';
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
    return chofer.camionId == null && camiones.any(camionLibre)
        ? null
        : 'Sin camión asignado';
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

/// Reparte [puntos] entre [choferes] en partes iguales (como mucho 1 de
/// diferencia), cada grupo en una zona compacta y ya en orden de visita.
/// [origenes] (uno por chofer, null si no se conoce) acerca cada zona a quien
/// parte cerca de ella.
List<List<PuntoPropuesto>> repartir(
  List<PuntoPropuesto> puntos,
  int choferes, {
  List<GeoPunto?> origenes = const <GeoPunto?>[],
}) {
  if (choferes <= 0) {
    return const <List<PuntoPropuesto>>[];
  }
  final porPrioridad = <PuntoPropuesto>[...puntos]
    ..sort((a, b) {
      if (a.lleno != b.lleno) {
        return a.lleno ? -1 : 1;
      }
      final c = b.porcentaje.compareTo(a.porcentaje);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
  GeoPunto? origen(int i) => i < origenes.length ? origenes[i] : null;
  final zonas = _zonas(porPrioridad, <GeoPunto?>[
    for (var i = 0; i < choferes; i++) origen(i),
  ]);
  return <List<PuntoPropuesto>>[
    for (var i = 0; i < zonas.length; i++)
      ordenarVisita(zonas[i], origen(i) ?? plantaTerranova),
  ];
}

/// Lo que un chofer pide en la selección automática. [semilla] es el primer
/// punto que ya tenía, para completar la misma zona.
class Turno {
  const Turno({
    required this.origen,
    required this.cantidad,
    this.destino = plantaTerranova,
    this.semilla,
  });

  final GeoPunto origen;
  final GeoPunto destino;
  final int cantidad;
  final PuntoPropuesto? semilla;
}

/// Elige puntos por turnos: cada chofer toma su siguiente mejor punto según el
/// [criterio] y su propio origen, sin repetir, hasta completar su cantidad.
/// Devuelve los puntos de cada turno en el orden en que se eligieron. Usa
/// distancias en línea recta, igual que el servidor al llegar el GPS.
///
/// - Más cercanos: los más cercanos al origen.
/// - Zona más lejana: el más lejano del origen y sus vecinos más cercanos.
/// - En el camino: los de menor desvío en el trayecto origen → destino.
List<List<PuntoPropuesto>> seleccionar(
  List<PuntoPropuesto> puntos,
  List<Turno> turnos, {
  required Criterio criterio,
  required bool priorizarLleno,
}) {
  final libres = <PuntoPropuesto>[...puntos]
    ..sort((a, b) => a.id.compareTo(b.id));
  final elegidos = <List<PuntoPropuesto>>[
    for (var i = 0; i < turnos.length; i++) <PuntoPropuesto>[],
  ];
  final semillas = <PuntoPropuesto?>[for (final t in turnos) t.semilla];

  var avanzo = true;
  while (avanzo && libres.isNotEmpty) {
    avanzo = false;
    for (var i = 0; i < turnos.length && libres.isNotEmpty; i++) {
      final turno = turnos[i];
      if (elegidos[i].length >= turno.cantidad) {
        continue;
      }
      double puntaje(PuntoPropuesto p) => switch (criterio) {
        Criterio.cercanos => _km(turno.origen, p.posicion),
        Criterio.enCamino =>
          _km(turno.origen, p.posicion) + _km(p.posicion, turno.destino),
        Criterio.zonaLejana => switch (semillas[i]) {
          null => -_km(turno.origen, p.posicion),
          final s => _km(s.posicion, p.posicion),
        },
      };
      var mejor = libres.first;
      var menor = double.infinity;
      var conLleno = false;
      for (final p in libres) {
        final lleno = priorizarLleno && p.lleno;
        if (conLleno && !lleno) {
          continue;
        }
        final valor = puntaje(p);
        if (lleno != conLleno || valor < menor) {
          mejor = p;
          menor = valor;
          conLleno = lleno;
        }
      }
      semillas[i] ??= mejor;
      elegidos[i].add(mejor);
      libres.remove(mejor);
      avanzo = true;
    }
  }
  return elegidos;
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
) {
  final k = origenes.length;
  final sinOrigenes = origenes.every((GeoPunto? o) => o == null);
  if (puntos.isEmpty || (sinOrigenes && puntos.length <= k)) {
    return <List<PuntoPropuesto>>[
      for (var i = 0; i < k; i++)
        <PuntoPropuesto>[if (i < puntos.length) puntos[i]],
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
