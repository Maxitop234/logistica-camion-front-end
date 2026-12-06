import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/reparto_rutas.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import '../../support/admin_harness.dart';
import '../../support/ruta_fixture.dart';

/// De norte a sur, separados para poder tocarlos en el mapa.
double _latitud(int id) => -38.70 - id * 0.01;

PuntoPropuesto _punto(int id, {bool lleno = false, double? latitud}) =>
    PuntoPropuesto(
      id: id,
      nombre: 'P$id',
      posicion: GeoPunto(latitud ?? _latitud(id), -72.6),
      porcentaje: lleno ? 95 : 80,
      lleno: lleno,
    );

Map<String, Object?> _disponibles({bool conPosicion = true}) =>
    <String, Object?>{
      'activos': 5,
      'alto': 3,
      'lleno': 1,
      'en_otra_ruta': 0,
      'puntos': <Object?>[
        for (var id = 1; id <= 4; id++)
          <String, Object?>{
            'id': id,
            'nombre': 'Punto $id',
            'latitud': _latitud(id),
            'longitud': -72.6,
            'estado_llenado': id == 4 ? 'lleno' : 'alto',
            'porcentaje_llenado': id == 4 ? 95 : 80,
          },
      ],
      'no_disponibles': <Object?>[
        <String, Object?>{
          'id': 9,
          'nombre': 'Punto 9',
          'latitud': -38.72,
          'longitud': -72.57,
          'motivo': 'Nivel menor a Alto',
        },
      ],
      'ultimas_posiciones': <Object?>[
        if (conPosicion)
          for (final int chofer in <int>[1, 2])
            <String, Object?>{
              'chofer_id': chofer,
              'latitud': chofer == 1 ? -38.70 : -38.75,
              'longitud': -72.6,
              'capturado_en': DateTime.now()
                  .subtract(const Duration(hours: 3))
                  .toUtc()
                  .toIso8601String(),
            },
      ],
    };

Future<RequestLog> _abrir(
  WidgetTester tester, {
  bool conPosicion = true,
  int estadoAlCrear = 201,
}) => pumpAdminSection(tester, 'Rutas', (metodo, ruta) {
  if (metodo == 'POST' && ruta == '/rutas/generar') {
    return estadoAlCrear == 201
        ? jsonResponse(rutaActivaJson(), 201)
        : jsonResponse(<String, Object?>{
            'message': 'Algún punto ya no está disponible.',
          }, estadoAlCrear);
  }
  final data = switch (ruta) {
    '/choferes' => <Object?>[
      for (final int id in <int>[1, 2])
        <String, Object?>{
          'id': id,
          'email': 'c$id@ecoruta.test',
          'is_active': true,
          'nombre': 'Chofer $id',
          'licencia': <String, Object?>{
            'estado': 'verificada',
            'tiene_archivo': true,
          },
          'disponible': true,
          'camion_actual': <String, Object?>{'id': id, 'patente': 'AA111$id'},
        },
    ],
    '/camiones' => <Object?>[
      for (final int id in <int>[1, 2])
        <String, Object?>{
          'id': id,
          'patente': 'AA111$id',
          'marca': 'M',
          'modelo': 'N',
          'anio': 2020,
          'capacidad_kg': '5000',
          'estado_operativo': 'disponible',
          'chofer_actual': <String, Object?>{'id': id, 'nombre': 'x'},
        },
    ],
    '/rutas/multiples/disponibles' => _disponibles(conPosicion: conPosicion),
    '/rutas/multiples/previsualizar' => <String, Object?>{'rutas': <Object?>[]},
    _ => <Object?>[],
  };
  return jsonResponse(<String, Object?>{'data': data});
}, size: const Size(1400, 4200));

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _elegirChofer(WidgetTester tester) async {
  await _tocar(
    tester,
    find
        .ancestor(
          of: find.text('Selecciona un chofer'),
          matching: find.byType(InkWell),
        )
        .first,
  );
  await tester.tap(find.text('Chofer 1').last);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Finder _marcador(int id) => find.byTooltip(RegExp('^Punto $id: '));

String _cantidad(WidgetTester tester) => tester
    .widget<TextField>(find.widgetWithText(TextField, 'Cantidad'))
    .controller!
    .text;

List<int> _ids(Object? ids) => (ids! as List<dynamic>).cast<int>()..sort();

void main() {
  test('por cercanía y, a la misma distancia, el más lleno', () {
    final puntos = <PuntoPropuesto>[
      _punto(1, latitud: -38.75),
      _punto(2, latitud: -38.71),
      _punto(3, latitud: -38.71, lleno: true),
    ];

    expect(
      porCercania(puntos, const GeoPunto(-38.70, -72.6)).map((p) => p.id),
      <int>[3, 2, 1],
    );
  });

  test('referencia: mapa, GPS reciente, última posición o ninguna', () {
    final ahora = DateTime.utc(2026, 11, 30, 12);
    const mapa = GeoPunto(-38.1, -72.6);
    const gps = GeoPunto(-38.2, -72.6);
    const ultima = GeoPunto(-38.3, -72.6);
    final datos = PuntosParaRepartir(
      activos: 0,
      alto: 0,
      lleno: 0,
      enOtraRuta: 0,
      puntos: const <PuntoPropuesto>[],
      origenesGps: const <int, GeoPunto>{1: gps},
      ultimas: <int, PosicionConocida>{
        1: PosicionConocida(gps, ahora),
        2: PosicionConocida(ultima, DateTime.utc(2026, 11, 30, 9)),
      },
    );
    String? aviso(int chofer, [GeoPunto? origen]) =>
        datos.avisoReferencia(chofer, origen, Criterio.cercanos, ahora);

    expect(datos.referencia(1, mapa), mapa);
    expect(datos.referencia(1, null), gps);
    expect(datos.referencia(2, null), ultima);
    expect(datos.referencia(3, null), isNull);
    expect(aviso(1), isNull);
    expect(aviso(2), contains('última posición conocida (hace 3 h)'));
    expect(aviso(3), sinUbicacion);
    expect(aviso(3, mapa), isNull);
  });

  test('por turnos: cada chofer toma su más cercano hasta su cantidad', () {
    final puntos = <PuntoPropuesto>[for (var i = 0; i < 7; i++) _punto(i)];
    const norte = GeoPunto(-38.699, -72.6);
    const sur = GeoPunto(-38.761, -72.6);
    const centro = GeoPunto(-38.729, -72.6);
    List<List<int>> ids(List<int> cupos, List<GeoPunto?> referencias) =>
        <List<int>>[
          for (final ruta in repartirPorCriterio(
            puntos,
            cupos,
            origenes: referencias,
            referencias: referencias,
          ).rutas)
            ruta.map((p) => p.id).toList()..sort(),
        ];

    expect(ids(<int>[3, 1], <GeoPunto?>[norte, sur]), <List<int>>[
      <int>[0, 1, 2],
      <int>[6],
    ]);
    expect(ids(<int>[3, 2, 1], <GeoPunto?>[norte, sur, centro]), <List<int>>[
      <int>[0, 1, 2],
      <int>[5, 6],
      <int>[3],
    ]);
  });

  testWidgets('una ruta: agregar, quitar y volver a la selección automática', (
    tester,
  ) async {
    final log = await _abrir(tester);
    await _elegirChofer(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Cantidad'), '2');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _tocar(tester, find.text('Más cercanos al chofer'));
    expect(
      find.textContaining('última posición conocida (hace 3 h)'),
      findsOneWidget,
    );
    // La vista previa pide el recorrido solo cuando se conoce el GPS.
    expect(find.textContaining('— km, — min'), findsOneWidget);
    expect(find.byTooltip(RegExp('no se puede agregar')), findsOneWidget);

    await _tocar(tester, _marcador(4));
    expect(_cantidad(tester), '3');
    expect(find.text('Personalizada'), findsOneWidget);
    await _tocar(tester, _marcador(1));
    expect(_cantidad(tester), '2');

    await _tocar(tester, find.text('Volver a selección automática'));
    expect(find.text('Personalizada'), findsNothing);
    expect(_cantidad(tester), '2');
    await _tocar(tester, find.text('Generar ruta'));

    final cuerpo = log.bodies.last;
    expect(cuerpo['criterio'], 'cercanos');
    expect(cuerpo.containsKey('manual'), isFalse);
    expect(_ids(cuerpo['punto_ids']), <int>[1, 2]);
  });

  testWidgets('una ruta: un rechazo conserva lo elegido a mano', (
    tester,
  ) async {
    final log = await _abrir(tester, estadoAlCrear: 409);
    await _elegirChofer(tester);
    await _tocar(tester, _marcador(2));
    await _tocar(tester, find.text('Generar ruta'));

    expect(log.bodies.last['manual'], isTrue);
    expect(_ids(log.bodies.last['punto_ids']), <int>[1, 3, 4]);
    expect(find.text('Algún punto ya no está disponible.'), findsOneWidget);
    expect(find.text('Personalizada'), findsOneWidget);
    expect(_cantidad(tester), '3');

    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin ninguna posición no se puede elegir por cercanía', (
    tester,
  ) async {
    await _abrir(tester, conPosicion: false);
    await _elegirChofer(tester);

    expect(find.text(sinUbicacion), findsOneWidget);
    final selector = tester.widget<SegmentedButton<Criterio?>>(
      find.byType(SegmentedButton<Criterio?>),
    );
    expect(selector.segments.last.enabled, isFalse);
  });

  testWidgets('varios choferes: reasignar desde el mapa y volver', (
    tester,
  ) async {
    final log = await _abrir(tester);
    await _tocar(tester, find.text('Generar rutas para varios choferes'));
    await _tocar(tester, find.text('Chofer 1'));
    await _tocar(tester, find.text('Chofer 2'));
    await _tocar(tester, find.text('Más cercanos al chofer'));
    expect(find.text('Criterio: Más cercanos al chofer'), findsNWidgets(2));

    // El punto 1 está junto al primer chofer; pasa al segundo.
    await _tocar(tester, _marcador(1));
    expect(find.text('Asignar «Punto 1» a:'), findsOneWidget);
    await _tocar(
      tester,
      find.descendant(
        of: find.byType(SimpleDialog),
        matching: find.text('Chofer 2'),
      ),
    );
    expect(find.textContaining('1 puntos ('), findsOneWidget);
    expect(find.textContaining('3 puntos ('), findsOneWidget);
    expect(find.text('Criterio: Personalizada'), findsNWidgets(2));

    await _tocar(tester, find.text('Confirmar y crear 2 rutas'));
    await _tocar(tester, find.text('Crear rutas'));
    final rutas = (log.bodies.last['rutas'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(rutas.map((r) => r['manual']), <bool>[true, true]);
    expect(rutas.map((r) => r['cantidad']), <int>[1, 3]);
    expect(_ids(rutas.last['punto_ids']), contains(1));
  });

  testWidgets(
    'varios choferes: repartir en partes iguales vuelve a automático',
    (tester) async {
      await _abrir(tester);
      await _tocar(tester, find.text('Generar rutas para varios choferes'));
      await _tocar(tester, find.text('Chofer 1'));
      await _tocar(tester, find.text('Chofer 2'));
      await _tocar(tester, _marcador(1));
      await _tocar(
        tester,
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text('Sin asignar'),
        ),
      );
      expect(find.text('Sin asignar (1)'), findsOneWidget);
      expect(find.text('Criterio: Personalizada'), findsOneWidget);

      await _tocar(tester, find.text('Repartir en partes iguales'));
      expect(find.text('Sin asignar (0)'), findsOneWidget);
      expect(find.text('Criterio: Personalizada'), findsNothing);

      await tester.binding.setSurfaceSize(const Size(360, 780));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
