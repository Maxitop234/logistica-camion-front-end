import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/reparto_rutas.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';
import 'package:logistica_camion_front_end/features/rutas/presentation/planificador_rutas_screen.dart';

import '../../support/admin_harness.dart';

PuntoPropuesto _p(
  int id,
  double latitud, [
  double longitud = -72.6,
  bool lleno = false,
]) => PuntoPropuesto(
  id: id,
  nombre: 'P$id',
  posicion: GeoPunto(latitud, longitud),
  porcentaje: lleno ? 95 : 80,
  lleno: lleno,
);

/// A, B cerca del origen; C a medio camino; D y E al sur; F a un costado.
List<PuntoPropuesto> _fila([Set<int> llenos = const <int>{}]) =>
    <PuntoPropuesto>[
      _p(1, -38.701, -72.6, llenos.contains(1)),
      _p(2, -38.705, -72.6, llenos.contains(2)),
      _p(3, -38.740, -72.6, llenos.contains(3)),
      _p(4, -38.790, -72.6, llenos.contains(4)),
      _p(5, -38.788, -72.6, llenos.contains(5)),
      _p(6, -38.730, -72.66, llenos.contains(6)),
    ];

const Turno _turno = Turno(
  origen: GeoPunto(-38.70, -72.6),
  destino: GeoPunto(-38.76, -72.6),
  cantidad: 3,
);

List<int> _elegidos(
  Criterio criterio, {
  Set<int> llenos = const <int>{},
  bool priorizar = false,
}) => <int>[
  for (final p in seleccionar(
    _fila(llenos),
    <Turno>[_turno],
    criterio: criterio,
    priorizarLleno: priorizar,
  ).single)
    p.id,
];

Map<String, Object?> _punto(int id) => <String, Object?>{
  'id': id,
  'nombre': 'Punto $id',
  'sector': id.isEven ? 'Norte' : 'Sur',
  'latitud': -38.73 - id * 0.001,
  'longitud': -72.6,
  'estado_llenado': 'lleno',
  'porcentaje_llenado': 95,
};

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

/// Abre el planificador con [puntos] disponibles. Los choferes de [conGps]
/// tienen posición reciente; [perdidos] se retira tras el primer intento de
/// confirmar, que se rechaza.
Future<RequestLog> _abrir(
  WidgetTester tester, {
  required int puntos,
  int sugeridas = 2,
  int maximo = 98,
  List<int> conGps = const <int>[1, 2],
  Set<int>? perdidos,
  String boton = 'Generar ruta',
}) async {
  var rechazado = false;
  final log = await pumpAdminSection(tester, 'Rutas', (metodo, ruta) {
    if (metodo == 'POST' && ruta == '/rutas/multiples') {
      if (perdidos != null && !rechazado) {
        rechazado = true;
        return jsonResponse(<String, Object?>{
          'message':
              'No se crearon las rutas. Punto 1 (quedó en otra ruta de esa '
              'fecha).',
        }, 409);
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[
          <String, Object?>{'id': 31},
        ],
      }, 201);
    }
    final data = switch (ruta) {
      '/choferes' => <Object?>[_chofer(1), _chofer(2), _chofer(3)],
      '/camiones' => <Object?>[_camion(1), _camion(2), _camion(3)],
      '/rutas/multiples/disponibles' => <String, Object?>{
        'activos': 20,
        'alto': 0,
        'lleno': puntos,
        'en_otra_ruta': 0,
        'paradas_sugeridas': sugeridas,
        'max_paradas': maximo,
        'origenes_gps': <Object?>[
          for (final id in conGps)
            <String, Object?>{
              'chofer_id': id,
              'latitud': -38.72,
              'longitud': -72.6,
            },
        ],
        'puntos': <Object?>[
          for (var i = 1; i <= puntos; i++)
            if (!rechazado || !perdidos!.contains(i)) _punto(i),
        ],
      },
      '/rutas/multiples/previsualizar' => <String, Object?>{
        'rutas': <Object?>[],
      },
      _ => <Object?>[],
    };
    return jsonResponse(<String, Object?>{'data': data});
  }, size: const Size(1400, 2400));
  await tester.ensureVisible(find.text(boton));
  await tester.tap(find.text(boton));
  await tester.pumpAndSettle();
  expect(find.byType(PlanificadorRutasScreen), findsOneWidget);
  return log;
}

Future<void> _tocar(WidgetTester tester, Finder objetivo) async {
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<List<dynamic>> _confirmar(WidgetTester tester, RequestLog log) async {
  await _tocar(tester, find.textContaining('Confirmar y crear'));
  await _tocar(tester, find.text('Crear rutas'));
  return log.bodies.last['rutas'] as List<dynamic>;
}

List<Object?> _ids(List<dynamic> rutas) => <Object?>[
  for (final r in rutas) ...(r as Map)['punto_ids'] as List<dynamic>,
];

bool _puedeConfirmar(WidgetTester tester) {
  final boton = find.ancestor(
    of: find.textContaining('Confirmar y crear'),
    matching: find.bySubtype<FilledButton>(),
  );
  return tester.widget<FilledButton>(boton).onPressed != null;
}

void main() {
  test('más cercanos, zona lejana compacta y en el camino', () {
    expect(_elegidos(Criterio.cercanos), <int>[1, 2, 3]);
    expect(_elegidos(Criterio.zonaLejana), <int>[4, 5, 3]);
    expect(_elegidos(Criterio.enCamino).toSet(), <int>{1, 2, 3});
  });

  test('priorizar Lleno antepone los llenos dentro del criterio', () {
    expect(
      _elegidos(Criterio.cercanos, llenos: <int>{3, 4}, priorizar: true),
      <int>[3, 4, 1],
    );
    expect(_elegidos(Criterio.cercanos, llenos: <int>{3, 4}), <int>[1, 2, 3]);
  });

  test('reparte por turnos entre 2 y 3 choferes sin repetir puntos', () {
    for (final choferes in <int>[2, 3]) {
      final grupos = seleccionar(
        _fila(),
        <Turno>[
          const Turno(origen: GeoPunto(-38.70, -72.6), cantidad: 2),
          const Turno(origen: GeoPunto(-38.79, -72.6), cantidad: 2),
          if (choferes == 3)
            const Turno(origen: GeoPunto(-38.73, -72.66), cantidad: 2),
        ],
        criterio: Criterio.cercanos,
        priorizarLleno: true,
      );
      expect(grupos.map((g) => g.length), everyElement(2));
      final todos = <int>[for (final g in grupos) ...g.map((p) => p.id)];
      expect(todos.toSet(), hasLength(choferes * 2));
      // Cada uno parte por lo más cercano a su origen.
      expect(grupos[0].first.id, 1);
      expect(grupos[1].first.id, 4);
    }
  });

  test('el reparto de la selección manual es equitativo y por cercanía', () {
    final puntos = <PuntoPropuesto>[
      for (var i = 1; i <= 12; i++)
        _p(i, i.isEven ? -38.71 - i * 0.0001 : -38.77 - i * 0.0001),
    ];
    for (final grupo in repartir(puntos, 2)) {
      expect(grupo, hasLength(6));
      expect(grupo.map((p) => p.id.isEven).toSet(), hasLength(1));
    }
    expect(repartir(puntos, 1).single, hasLength(12));
    expect(repartir(puntos, 3).map((g) => g.length).toList(), everyElement(4));
  });

  testWidgets('quitar libera el punto sin traer otro y se puede completar', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 6);
    await _tocar(tester, find.text('Chofer 1'));
    await _tocar(tester, find.text('Chofer 2'));
    expect(find.textContaining('2 puntos (2 Lleno, 0 Alto)'), findsNWidgets(2));
    expect(find.text('Sin asignar (2)'), findsOneWidget);
    expect(find.textContaining('Completar hasta'), findsNothing);

    await _tocar(tester, find.text('Desplegar todos'));
    await _tocar(tester, find.byTooltip('Ajustar Punto 1'));
    await _tocar(tester, find.text('Quitar de la ruta'));
    expect(find.textContaining('1 de 2 puntos'), findsOneWidget);
    expect(find.text('Sin asignar (3)'), findsOneWidget);

    await _tocar(tester, find.text('Completar hasta 2'));
    expect(find.textContaining('1 de 2 puntos'), findsNothing);
    // El quitado a propósito no vuelve.
    expect(find.byTooltip('Ajustar Punto 1'), findsNothing);

    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(1400, 2400));
    await tester.pumpAndSettle();

    final enviadas = await _confirmar(tester, log);
    expect(_ids(enviadas).toSet(), hasLength(4));
    expect(_ids(enviadas), isNot(contains(1)));
    expect(find.text('Se creó la ruta #31.'), findsOneWidget);
  });

  testWidgets('selección manual: seleccionar todos, limpiar y repartir', (
    tester,
  ) async {
    final log = await _abrir(
      tester,
      puntos: 5,
      boton: 'Generar rutas para varios choferes',
    );
    await _tocar(tester, find.text('Chofer 1'));
    await _tocar(tester, find.text('Chofer 2'));
    await _tocar(tester, find.text('Manual'));
    expect(_puedeConfirmar(tester), isFalse);

    await _tocar(tester, find.text('Seleccionar todos'));
    expect(find.text('Sin asignar (0)'), findsOneWidget);
    await _tocar(tester, find.text('Limpiar'));
    expect(find.text('Sin asignar (5)'), findsOneWidget);

    await _tocar(tester, find.widgetWithText(CheckboxListTile, 'Punto 2'));
    await _tocar(tester, find.widgetWithText(CheckboxListTile, 'Punto 3'));
    await _tocar(tester, find.widgetWithText(CheckboxListTile, 'Punto 4'));
    final enviadas = await _confirmar(tester, log);
    expect(_ids(enviadas).toSet(), <int>{2, 3, 4});
    expect(
      enviadas.map((r) => ((r as Map)['punto_ids'] as List).length).toList()
        ..sort(),
      <int>[1, 2],
    );
  });

  testWidgets('sin GPS en automático se envía el criterio sin puntos', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 4, conGps: const <int>[]);
    await _tocar(tester, find.text('Chofer 1'));
    await _tocar(tester, find.text('Zona más lejana'));
    expect(
      find.textContaining(
        'la selección y el recorrido se harán cuando active el GPS',
      ),
      findsOneWidget,
    );
    expect(log.lines, isNot(contains('POST /rutas/multiples/previsualizar')));

    final enviada =
        (await _confirmar(tester, log)).single as Map<String, dynamic>;
    expect(enviada.containsKey('punto_ids'), isFalse);
    expect(enviada['seleccion'], <String, Object?>{
      'criterio': 'zona_lejana',
      'cantidad': 2,
      'priorizar_lleno': true,
    });
  });

  testWidgets('avisa y bloquea al superar el máximo de paradas', (
    tester,
  ) async {
    await _abrir(tester, puntos: 5, maximo: 3);
    await _tocar(tester, find.text('Chofer 1'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Puntos por chofer'),
      '9',
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('El máximo por ruta es 3: se usarán 3.'), findsOneWidget);
    expect(find.textContaining('3 puntos (3 Lleno'), findsOneWidget);

    await _tocar(tester, find.text('Manual'));
    await _tocar(tester, find.text('Seleccionar todos'));
    expect(find.textContaining('el máximo por ruta es 3'), findsOneWidget);
    expect(_puedeConfirmar(tester), isFalse);
  });

  testWidgets('tras un rechazo se retira el punto perdido sin reconfigurar', (
    tester,
  ) async {
    final log = await _abrir(tester, puntos: 6, perdidos: <int>{1});
    await _tocar(tester, find.text('Chofer 1'));
    await _tocar(tester, find.byTooltip('Más puntos para Chofer 1'));
    expect(find.textContaining('3 puntos (3 Lleno'), findsOneWidget);

    await _confirmar(tester, log);

    expect(find.textContaining('No se crearon las rutas'), findsOneWidget);
    expect(find.textContaining('2 de 3 puntos'), findsOneWidget);
    await _tocar(tester, find.text('Completar hasta 3'));
    final enviadas = await _confirmar(tester, log);
    expect(_ids(enviadas), hasLength(3));
    expect(_ids(enviadas), isNot(contains(1)));
  });
}
