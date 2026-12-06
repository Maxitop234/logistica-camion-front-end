import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/reparto_rutas.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';
import 'package:logistica_camion_front_end/features/rutas/presentation/rutas_multiples_screen.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _punto(int id, {double latitud = -38.73}) =>
    <String, Object?>{
      'id': id,
      'nombre': 'Punto $id',
      'latitud': latitud - id * 0.001,
      'longitud': -72.6,
      'estado_llenado': 'lleno',
      'porcentaje_llenado': 95,
    };

List<PuntoPropuesto> _puntos(int n) => <PuntoPropuesto>[
  for (var i = 1; i <= n; i++)
    PuntoPropuesto(
      id: i,
      nombre: 'P$i',
      posicion: GeoPunto(
        i.isEven ? -38.71 - i * 0.0001 : -38.77 - i * 0.0001,
        -72.6,
      ),
      porcentaje: 80,
      lleno: false,
    ),
];

Map<String, Object?> _chofer(int id) => <String, Object?>{
  'id': id,
  'email': 'c$id@ecoruta.test',
  'is_active': true,
  'nombre': 'Chofer $id',
  'disponible': true,
  'camion_actual': <String, Object?>{'id': id, 'patente': 'AA111$id'},
};

Map<String, Object?> _camion(int id) => <String, Object?>{
  'id': id,
  'patente': 'AA111$id',
  'marca': 'M',
  'modelo': 'N',
  'anio': 2020,
  'capacidad_kg': '5000',
  'estado_operativo': 'disponible',
  'chofer_actual': <String, Object?>{'id': id, 'nombre': 'x'},
};

Future<RequestLog> _abrir(WidgetTester tester, {required int puntos}) async {
  final log = await pumpAdminSection(tester, 'Rutas', (metodo, ruta) {
    final data = switch (ruta) {
      '/choferes' => <Object?>[_chofer(1), _chofer(2), _chofer(3)],
      '/camiones' => <Object?>[_camion(1), _camion(2), _camion(3)],
      '/rutas/multiples/disponibles' => <String, Object?>{
        'activos': 20,
        'alto': 0,
        'lleno': puntos + 1,
        'en_otra_ruta': 1,
        'puntos': <Object?>[for (var i = 1; i <= puntos; i++) _punto(i)],
      },
      '/rutas/multiples/previsualizar' => <String, Object?>{
        'rutas': <Object?>[],
      },
      _ => <Object?>[],
    };
    return jsonResponse(<String, Object?>{'data': data});
  }, size: const Size(1400, 3200));
  await tester.ensureVisible(find.text('Generar rutas para varios choferes'));
  await tester.tap(find.text('Generar rutas para varios choferes'));
  await tester.pumpAndSettle();
  expect(find.byType(RutasMultiplesScreen), findsOneWidget);
  return log;
}

Future<void> _marcar(WidgetTester tester, String nombre) async {
  await tester.ensureVisible(find.text(nombre));
  await tester.tap(find.text(nombre));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Texto de los campos «Puntos asignados», en orden de pantalla.
List<String> _cantidades(WidgetTester tester) => <String>[
  for (final TextField campo in tester.widgetList<TextField>(
    find.byType(TextField),
  ))
    campo.controller!.text,
];

Future<void> _escribir(WidgetTester tester, int campo, String valor) async {
  await tester.enterText(find.byType(TextField).at(campo), valor);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

bool _puedeConfirmar(WidgetTester tester) {
  final boton = find.ancestor(
    of: find.textContaining('Confirmar y crear'),
    matching: find.bySubtype<FilledButton>(),
  );
  return tester.widget<FilledButton>(boton).onPressed != null;
}

void main() {
  test('reparte en partes iguales y con zonas compactas', () {
    expect(partesIguales(195, 2), <int>[98, 97]);
    expect(partesIguales(194, 3), <int>[65, 65, 64]);
    expect(
      repartir(_puntos(13), <int>[5, 4, 4]).rutas.map((g) => g.length),
      <int>[5, 4, 4],
    );
    for (final grupo in repartir(_puntos(12), <int>[6, 6]).rutas) {
      expect(grupo.map((p) => p.id.isEven).toSet(), hasLength(1));
    }
  });

  test('con menos cupos entran primero los más llenos', () {
    PuntoPropuesto punto(int id, bool lleno, int porcentaje, [int dia = 20]) =>
        PuntoPropuesto(
          id: id,
          nombre: 'P$id',
          posicion: const GeoPunto(-38.73, -72.6),
          porcentaje: porcentaje,
          lleno: lleno,
          lectura: DateTime.utc(2026, 11, dia),
        );
    final puntos = <PuntoPropuesto>[
      punto(1, false, 89),
      punto(2, true, 90),
      punto(3, true, 98, 21),
      punto(4, true, 98, 19),
    ];

    expect(porPrioridad(puntos).map((p) => p.id), <int>[4, 3, 2, 1]);
    final grupos = repartir(puntos, <int>[1, 1]);
    expect(grupos.rutas.expand((g) => g).map((p) => p.id).toSet(), <int>{4, 3});
    expect(grupos.sinAsignar.map((p) => p.id), <int>[2, 1]);
    expect(cantidadesQueCaben(<int>[5, 2], 6), <int>[4, 2]);
    expect(
      impedimentos(disponibles: 4, porChofer: <String, int>{'A': 1}),
      isEmpty,
    );
  });

  testWidgets('no permite más choferes que puntos', (tester) async {
    await _abrir(tester, puntos: 2);
    await _marcar(tester, 'Chofer 1');
    await _marcar(tester, 'Chofer 2');

    expect(find.text('No quedan puntos para otro chofer'), findsOneWidget);
    await _marcar(tester, 'Chofer 3');
    expect(find.text('Confirmar y crear 2 rutas'), findsOneWidget);
  });

  testWidgets('editar una cantidad no cambia las demás y deja sin asignar', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 5);
    await _marcar(tester, 'Chofer 1');
    await _marcar(tester, 'Chofer 2');
    expect(_cantidades(tester), <String>['3', '2']);
    expect(find.textContaining('Opciones avanzadas'), findsNothing);

    await _escribir(tester, 0, '1');
    expect(_cantidades(tester), <String>['1', '2']);
    expect(find.text('Sin asignar (2)'), findsOneWidget);
    expect(find.textContaining('Sin asignar: 2'), findsOneWidget);
    expect(_puedeConfirmar(tester), isTrue);

    // El máximo es lo que dejan libre los demás.
    await _escribir(tester, 0, '9');
    expect(_cantidades(tester), <String>['3', '2']);
    await _escribir(tester, 0, '1');
    expect(tester.widgetList<Slider>(find.byType(Slider)).last.max, 4);

    await tester.tap(find.text('Repartir en partes iguales'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(_cantidades(tester), <String>['3', '2']);

    // Marcar otro chofer reparte de nuevo y avisa si había cambios.
    await _escribir(tester, 0, '1');
    await _marcar(tester, 'Chofer 3');
    expect(_cantidades(tester), <String>['2', '2', '1']);
    expect(find.textContaining('Las cantidades editadas'), findsOneWidget);

    await _escribir(tester, 0, '1');
    // El aviso inferior tapa el botón hasta que se va.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar y crear 3 rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear rutas'));
    await tester.pumpAndSettle();
    expect(
      <Object?>[
        for (final r in log.bodies.last['rutas'] as List<dynamic>)
          (r as Map)['cantidad'],
      ],
      <int>[1, 2, 1],
    );
  });

  testWidgets('mover recalcula ambos choferes y confirmar crea las rutas', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 4);
    expect(find.textContaining('Por repartir: 4'), findsOneWidget);
    await _marcar(tester, 'Chofer 1');
    await _marcar(tester, 'Chofer 2');
    expect(find.textContaining('2 puntos (2 Lleno, 0 Alto)'), findsNWidgets(2));

    // Las paradas vienen plegadas: solo el resumen de cada chofer.
    expect(find.byTooltip('Mover Punto 1'), findsNothing);
    await tester.ensureVisible(find.text('Desplegar todos'));
    await tester.tap(find.text('Desplegar todos'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mover Punto 4'), findsOneWidget);

    log.bodies.clear();
    final mover = find.byTooltip('Mover Punto 1');
    await tester.ensureVisible(mover);
    await tester.tap(mover);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Pasar a').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.textContaining('3 puntos (3 Lleno'), findsOneWidget);
    expect(find.textContaining('1 puntos (1 Lleno'), findsOneWidget);
    expect(find.textContaining('Reparto desbalanceado'), findsOneWidget);
    expect(log.bodies.single['rutas'], hasLength(2));
    expect(log.lines, isNot(contains('POST /rutas/multiples')));

    // En un celular tampoco se desborda.
    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(1400, 3200));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirmar y crear 2 rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear rutas'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /rutas/multiples'));
    final enviadas = log.bodies.last['rutas'] as List<dynamic>;
    final ids = <Object?>[
      for (final r in enviadas) ...(r as Map)['punto_ids'] as List<dynamic>,
    ];
    expect(ids.toSet(), hasLength(4));
    expect(ids, hasLength(4));
  });

  testWidgets('elegir por camión, trayecto para todos y uno personalizado', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 4);
    await tester.ensureVisible(find.text('Elegir por camión'));
    await tester.tap(find.text('Elegir por camión'));
    await tester.pumpAndSettle();
    await _marcar(tester, 'AA1111 · M N');
    await _marcar(tester, 'AA1112 · M N');
    expect(find.textContaining('Chofer Chofer 1 · 2 puntos'), findsOneWidget);
    // Sin GPS de los choferes las rutas quedan a la espera.
    expect(find.textContaining('— km, — min'), findsNWidgets(2));

    Future<void> elegirPunto(Finder boton) async {
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pumpAndSettle();
      final dialogo = find.byType(AlertDialog).last;
      final mapa = find.descendant(
        of: dialogo,
        matching: find.byType(FlutterMap),
      );
      await tester.tapAt(tester.getCenter(mapa) + const Offset(60, 40));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar este punto'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    // Destino «para todos» y origen propio para el primero.
    expect(find.text('Personalizado'), findsNothing);
    await elegirPunto(find.text('Elegir en el mapa').last);
    log.bodies.clear();
    await tester.ensureVisible(
      find.byTooltip('Cambiar origen o destino de Chofer 1'),
    );
    await tester.tap(find.byTooltip('Cambiar origen o destino de Chofer 1'));
    await tester.pumpAndSettle();
    await elegirPunto(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Elegir en el mapa'),
          )
          .first,
    );
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();

    expect(find.text('Personalizado'), findsOneWidget);
    expect(find.textContaining('— km, — min'), findsOneWidget);

    await tester.tap(find.text('Confirmar y crear 2 rutas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Crear rutas'));
    await tester.pumpAndSettle();

    final enviadas = <int, Map<String, dynamic>>{
      for (final r in log.bodies.last['rutas'] as List<dynamic>)
        (r as Map<String, dynamic>)['chofer_id'] as int: r,
    };
    expect((enviadas[1]!['origen'] as Map)['tipo'], 'manual');
    expect(enviadas[2]!.containsKey('origen'), isFalse);
    expect(enviadas[1]!['destino'], enviadas[2]!['destino']);
    expect((enviadas[2]!['destino'] as Map)['tipo'], 'manual');
  });

  testWidgets('leyenda con «Sin asignar» y recorrido pendiente', (
    tester,
  ) async {
    await _abrir(tester, puntos: 5);
    expect(find.text('Sin asignar (5)'), findsOneWidget);
    expect(find.text('Origen/Destino elegido'), findsOneWidget);

    await _marcar(tester, 'Chofer 1');
    await _marcar(tester, 'Chofer 2');
    expect(find.text('Sin asignar (0)'), findsOneWidget);
    expect(
      find.textContaining(
        'Recorrido pendiente: se calculará cuando active el GPS · — km, — min',
      ),
      findsNWidgets(2),
    );
  });

  test('con orígenes conocidos cada chofer recibe la zona cercana', () {
    final grupos = repartir(
      _puntos(8),
      <int>[4, 4],
      origenes: const <GeoPunto?>[
        GeoPunto(-38.771, -72.6),
        GeoPunto(-38.711, -72.6),
      ],
    );

    expect(grupos.rutas[0].every((p) => p.id.isOdd), isTrue);
    expect(grupos.rutas[1].every((p) => p.id.isEven), isTrue);
  });

  test('los puntos sin medición que tocan por calendario van al final', () {
    PuntoPropuesto.fromJson(<String, dynamic>{
      'id': 9,
      'latitud': -38.7,
      'longitud': -72.6,
      'motivo': 'calendario',
      'estado_llenado': null,
      'porcentaje_llenado': null,
      'lectura_en': null,
    });
    final calendario = PuntoPropuesto.fromJson(<String, dynamic>{
      'id': 1,
      'latitud': -38.7,
      'longitud': -72.6,
      'motivo': 'calendario',
      'estado_llenado': 'medio',
      'porcentaje_llenado': 50,
    });
    final alto = PuntoPropuesto.fromJson(<String, dynamic>{
      'id': 2,
      'latitud': -38.7,
      'longitud': -72.6,
      'motivo': 'medicion',
      'estado_llenado': 'alto',
      'porcentaje_llenado': 75,
    });

    expect(calendario.porCalendario, isTrue);
    expect(calendario.porcentaje, 0);
    expect(
      porPrioridad(<PuntoPropuesto>[calendario, alto]).map((p) => p.id),
      <int>[2, 1],
    );
  });
}
