import 'ruta_activa.dart';

/// Punto de la vista previa de rutas para varios choferes.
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

class RutaPropuesta {
  const RutaPropuesta({
    required this.choferId,
    required this.chofer,
    required this.camionId,
    required this.patente,
    required this.puntos,
  });

  final int choferId;
  final String chofer;
  final int camionId;
  final String patente;
  final List<PuntoPropuesto> puntos;

  RutaPropuesta con(List<PuntoPropuesto> puntos) => RutaPropuesta(
    choferId: choferId,
    chofer: chofer,
    camionId: camionId,
    patente: patente,
    puntos: puntos,
  );
}

/// Propuesta editable: mover puntos entre choferes o dejarlos sin ruta.
class Reparto {
  const Reparto({required this.rutas, required this.sinAsignar});

  factory Reparto.fromJson(Map<String, dynamic> json) {
    List<PuntoPropuesto> puntos(Object? lista) => <PuntoPropuesto>[
      for (final Object? p in lista as List<dynamic>? ?? const <dynamic>[])
        PuntoPropuesto.fromJson(p! as Map<String, dynamic>),
    ];
    return Reparto(
      rutas: <RutaPropuesta>[
        for (final Object? r in json['rutas'] as List<dynamic>)
          if (r case final Map<String, dynamic> m)
            RutaPropuesta(
              choferId: m['chofer_id'] as int,
              chofer: m['chofer'] as String,
              camionId: m['camion_id'] as int,
              patente: m['patente'] as String,
              puntos: puntos(m['puntos']),
            ),
      ],
      sinAsignar: puntos(json['sin_asignar']),
    );
  }

  final List<RutaPropuesta> rutas;
  final List<PuntoPropuesto> sinAsignar;

  /// Pasa el punto a la ruta [destino] (`null` = sin ruta).
  Reparto mover(PuntoPropuesto punto, int? destino) {
    List<PuntoPropuesto> sin(List<PuntoPropuesto> l) => <PuntoPropuesto>[
      for (final PuntoPropuesto p in l)
        if (p.id != punto.id) p,
    ];
    return Reparto(
      rutas: <RutaPropuesta>[
        for (var i = 0; i < rutas.length; i++)
          rutas[i].con(<PuntoPropuesto>[
            ...sin(rutas[i].puntos),
            if (i == destino) punto,
          ]),
      ],
      sinAsignar: <PuntoPropuesto>[
        ...sin(sinAsignar),
        if (destino == null) punto,
      ],
    );
  }

  /// Solo se crean las rutas con al menos un punto.
  List<Map<String, Object?>> cuerpo() => <Map<String, Object?>>[
    for (final RutaPropuesta r in rutas)
      if (r.puntos.isNotEmpty)
        <String, Object?>{
          'chofer_id': r.choferId,
          'camion_id': r.camionId,
          'punto_ids': <int>[for (final PuntoPropuesto p in r.puntos) p.id],
        },
  ];
}
