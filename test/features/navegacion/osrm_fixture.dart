import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

/// Respuesta OSRM de ejemplo: una calle recta al este (~870 m) con un giro a
/// la derecha a mitad de camino. El destino queda ~25 m fuera de la calle.
Map<String, Object?> osrmEjemplo({
  bool peaje = false,
  bool alternativa = false,
}) {
  Map<String, Object?> ruta({
    required double distancia,
    required double duracion,
    required bool peaje,
  }) => <String, Object?>{
    'distance': distancia,
    'duration': duracion,
    'geometry': <String, Object?>{
      'type': 'LineString',
      'coordinates': <Object?>[
        <double>[-72.60, -38.70],
        <double>[-72.595, -38.70],
        <double>[-72.59, -38.70],
      ],
    },
    'legs': <Object?>[
      <String, Object?>{
        'steps': <Object?>[
          <String, Object?>{
            'distance': distancia / 2,
            'duration': duracion / 2,
            'name': 'Av. Alemania',
            'maneuver': <String, Object?>{
              'type': 'depart',
              'location': <double>[-72.60, -38.70],
            },
            'intersections': <Object?>[<String, Object?>{}],
          },
          <String, Object?>{
            'distance': distancia / 2,
            'duration': duracion / 2,
            'name': 'Calle Bulnes',
            'maneuver': <String, Object?>{
              'type': 'turn',
              'modifier': 'right',
              'location': <double>[-72.595, -38.70],
            },
            'intersections': <Object?>[
              <String, Object?>{
                if (peaje) 'classes': <String>['toll'],
              },
            ],
          },
          <String, Object?>{
            'distance': 0,
            'duration': 0,
            'name': 'Calle Bulnes',
            'maneuver': <String, Object?>{
              'type': 'arrive',
              'location': <double>[-72.59, -38.70],
            },
            'intersections': <Object?>[<String, Object?>{}],
          },
        ],
      },
    ],
  };
  return <String, Object?>{
    'code': 'Ok',
    'routes': <Object?>[
      ruta(distancia: 870, duracion: 120, peaje: peaje),
      if (alternativa) ruta(distancia: 700, duracion: 150, peaje: false),
    ],
    'waypoints': <Object?>[
      <String, Object?>{
        'location': <double>[-72.60, -38.70],
        'distance': 2,
      },
      <String, Object?>{
        'location': <double>[-72.59, -38.70],
        'distance': 25,
      },
    ],
  };
}

/// Cliente HTTP que responde [osrmEjemplo] y registra las URL pedidas.
class OsrmFalso {
  OsrmFalso({this.peaje = false, this.alternativa = false});

  final bool peaje;
  final bool alternativa;
  final List<Uri> pedidos = <Uri>[];
  bool caido = false;

  /// Simula que no hay calle con el sentido pedido cerca del origen.
  bool rechazaRumbo = false;

  http.Client get cliente => MockClient((http.Request r) async {
    pedidos.add(r.url);
    if (caido) {
      return http.Response('error', 500);
    }
    if (rechazaRumbo && r.url.queryParameters.containsKey('bearings')) {
      return http.Response(
        jsonEncode(<String, Object?>{
          'code': 'NoSegment',
          'message': 'Could not find a matching segment for coordinate 0',
        }),
        400,
      );
    }
    return http.Response(
      jsonEncode(osrmEjemplo(peaje: peaje, alternativa: alternativa)),
      200,
    );
  });
}

/// Destino de ejemplo a ~25 m al sur del final de la calle.
const GeoPunto destinoEjemplo = GeoPunto(-38.7002, -72.59);
