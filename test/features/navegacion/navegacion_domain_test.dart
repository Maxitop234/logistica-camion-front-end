import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/navegacion/data/osrm_repository.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/geo.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/google_maps_url.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/instrucciones.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/tramo_navegacion.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import 'osrm_fixture.dart';

void main() {
  group('geometría', () {
    const linea = <GeoPunto>[
      GeoPunto(-38.70, -72.60),
      GeoPunto(-38.70, -72.595),
      GeoPunto(-38.70, -72.59),
    ];
    final acum = acumulado(linea);

    test('proyecta un punto sobre la línea y mide la distancia', () {
      final p = proyectar(linea, acum, const GeoPunto(-38.7003, -72.5925));
      expect(p.distanciaM, closeTo(33, 3));
      expect(p.progresoM, closeTo(acum[1] + acum[1] / 2, 15));
      expect(p.indice, 1);
    });

    test('tramo activo: del camión a la próxima parada, sin lo recorrido', () {
      const destino = GeoPunto(-38.70, -72.5925);
      final tramo = tramoActivoPlanificado(
        linea,
        destino: destino,
        posicion: const GeoPunto(-38.7001, -72.598),
      );
      expect(tramo.first.longitud, closeTo(-72.598, 1e-4));
      expect(tramo.last.longitud, closeTo(-72.5925, 1e-4));
      expect(tramo.length, 3); // inicio, vértice intermedio y destino
      // Sin GPS parte de la parada anterior; si el camión ya pasó el destino
      // y no hay parada anterior, el tramo parte del inicio de la ruta.
      final sinGps = tramoActivoPlanificado(
        linea,
        destino: destino,
        anterior: const GeoPunto(-38.70, -72.5975),
      );
      expect(sinGps.first.longitud, closeTo(-72.5975, 1e-4));
      final pasado = tramoActivoPlanificado(
        linea,
        destino: destino,
        posicion: const GeoPunto(-38.70, -72.591),
      );
      expect(pasado.first.longitud, closeTo(-72.60, 1e-4));
      expect(pasado.last.longitud, closeTo(-72.5925, 1e-4));
      expect(
        tramoActivoPlanificado(const <GeoPunto>[], destino: destino),
        isEmpty,
      );
    });

    test('puntoEn y desdeProgreso recorren la línea', () {
      final mitad = puntoEn(linea, acum, acum.last / 2);
      expect(mitad.longitud, closeTo(-72.595, 1e-4));
      final resto = desdeProgreso(linea, acum, acum[1] + 10);
      expect(resto.length, 2);
      expect(resto.last.longitud, -72.59);
    });

    test('rumbo al este es ~90°', () {
      expect(rumboGrados(linea[0], linea[1]), closeTo(90, 0.5));
    });
  });

  group('OSRM', () {
    test('interpreta pasos, peaje y acceso a pie', () {
      final t = TramoNavegacion.desdeOsrm(
        osrmEjemplo(peaje: true)['routes']! is List
            ? ((osrmEjemplo(peaje: true)['routes']! as List<Object?>).first!
                  as Map<String, dynamic>)
            : <String, dynamic>{},
        destino: destinoEjemplo,
        waypointDestino:
            (osrmEjemplo()['waypoints']! as List<Object?>)[1]!
                as Map<String, dynamic>,
      )!;
      expect(t.pasos.length, 3);
      expect(t.incluyePeaje, isTrue);
      expect(t.tieneAccesoAPie, isTrue);
      expect(t.accesoAPieM, closeTo(22, 4));
      // Cerca del inicio, la próxima maniobra es el giro (~435 m).
      expect(t.metrosAProximaManiobra(10), closeTo(425, 10));
      expect(t.indicePaso(10), 0);
      expect(t.indicePaso(500), 1);
    });

    test('elige más rápida y más corta con etiquetas', () {
      final json = osrmEjemplo(alternativa: true);
      final tramos = <TramoNavegacion>[
        for (final Object? r in json['routes']! as List<Object?>)
          TramoNavegacion.desdeOsrm(
            r! as Map<String, dynamic>,
            destino: destinoEjemplo,
          )!,
      ];
      final e = OsrmRepository.elegirAlternativas(tramos);
      expect(e.map((TramoNavegacion t) => t.etiqueta), <String>[
        'Más rápida',
        'Más corta',
      ]);
      expect(e.first.duracionS, lessThan(e.last.duracionS));
      expect(e.last.distanciaM, lessThan(e.first.distanciaM));
      expect(e.any((TramoNavegacion t) => t.incluyePeaje), isFalse);
    });

    test(
      'consulta con steps, geometría completa, annotations y alternativas',
      () async {
        final falso = OsrmFalso(alternativa: true);
        final tramos = await OsrmRepository(
          falso.cliente,
          baseUrl: 'https://osrm.test',
        ).rutaHacia(const GeoPunto(-38.70, -72.60), destinoEjemplo);
        final q = falso.pedidos.single.queryParameters;
        expect(q['steps'], 'true');
        expect(q['overview'], 'full');
        expect(q['geometries'], 'geojson');
        expect(q['annotations'], 'true');
        expect(q['alternatives'], '2');
        expect(tramos.length, 2);
        falso.caido = true;
        expect(
          OsrmRepository(
            falso.cliente,
            baseUrl: 'https://osrm.test',
          ).rutaHacia(const GeoPunto(-38.70, -72.60), destinoEjemplo),
          throwsA(isA<NavegacionException>()),
        );
      },
    );
  });

  group('instrucciones en español', () {
    PasoNavegacion paso(
      String tipo, {
      String? mod,
      String calle = '',
      int? salida,
    }) => PasoNavegacion(
      tipo: tipo,
      modificador: mod,
      nombreCalle: calle,
      distanciaM: 100,
      duracionS: 10,
      ubicacion: const GeoPunto(0, 0),
      inicioM: 0,
      salidaRotonda: salida,
    );

    test('giros, rotonda y llegada', () {
      expect(
        textoManiobra(paso('turn', mod: 'right', calle: 'Calle Bulnes')),
        'Gira a la derecha en Calle Bulnes',
      );
      expect(textoManiobra(paso('turn', mod: 'left')), 'Gira a la izquierda');
      expect(
        textoManiobra(paso('roundabout', salida: 2, calle: 'Av. Alemania')),
        'Rotonda: 2.ª salida → Av. Alemania',
      );
      expect(textoManiobra(paso('turn', mod: 'uturn')), 'Haz un retorno');
      expect(
        textoManiobra(paso('continue', mod: 'straight', calle: 'Caupolicán')),
        'Sigue recto por Caupolicán',
      );
      expect(textoManiobra(paso('arrive')), 'Llegas a tu destino');
    });

    test('íconos y distancias legibles', () {
      expect(iconoDeManiobra('turn', 'right'), IconoManiobra.derecha);
      expect(iconoDeManiobra('roundabout', null), IconoManiobra.rotonda);
      expect(iconoDeManiobra('arrive', null), IconoManiobra.llegada);
      expect(distanciaLegible(35), '35 m');
      expect(distanciaLegible(347), '350 m');
      expect(distanciaLegible(1240), '1,2 km');
      expect(duracionLegible(95), '2 min');
      expect(duracionLegible(3900), '1 h 05 min');
    });
  });

  test('enlace de Google Maps con todas las paradas pendientes', () {
    final uri = googleMapsUriParadas(const <GeoPunto>[
      GeoPunto(-38.71, -72.60),
      GeoPunto(-38.72, -72.61),
      GeoPunto(-38.73, -72.62),
    ], origen: const GeoPunto(-38.70, -72.59));
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['destination'], '-38.730000,-72.620000');
    expect(
      uri.queryParameters['waypoints'],
      '-38.710000,-72.600000|-38.720000,-72.610000',
    );
    expect(uri.queryParameters['origin'], '-38.700000,-72.590000');
    // Con una sola parada no hay waypoints.
    expect(
      googleMapsUriParadas(const <GeoPunto>[GeoPunto(-38.71, -72.60)])
          .queryParameters
          .containsKey('waypoints'),
      isFalse,
    );
    // Más de 9 intermedias: se recorta.
    final muchas = <GeoPunto>[
      for (var i = 0; i < 15; i++) GeoPunto(-38.7 - i / 100, -72.6),
    ];
    expect(
      googleMapsUriParadas(muchas).queryParameters['waypoints']!.split('|'),
      hasLength(maxWaypointsGoogleMaps),
    );
  });
}
