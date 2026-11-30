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
  }, size: const Size(1400, 2000));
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

bool _puedeConfirmar(WidgetTester tester) {
  final boton = find.ancestor(
    of: find.textContaining('Confirmar y crear'),
    matching: find.bySubtype<FilledButton>(),
  );
  return tester.widget<FilledButton>(boton).onPressed != null;
}

void main() {
  test('reparte en partes iguales y con zonas compactas', () {
    List<int> tamanos(int choferes) =>
        repartir(_puntos(13), choferes).rutas.map((g) => g.length).toList()
          ..sort((a, b) => b.compareTo(a));

    expect(tamanos(2), <int>[7, 6]);
    expect(tamanos(3), <int>[5, 4, 4]);
    for (final grupo in repartir(_puntos(12), 2).rutas) {
      expect(grupo.map((p) => p.id.isEven).toSet(), hasLength(1));
    }
  });

  test('un tope insuficiente deja puntos fuera y bloquea', () {
    final grupos = repartir(_puntos(13), 2, tope: 5);

    expect(grupos.sinAsignar, hasLength(3));
    expect(
      textoTope(choferes: 2, tope: 5, puntos: 13),
      '2 choferes × 5 = 10; hay 13 puntos: faltan 3 por asignar.',
    );
    expect(
      impedimentos(
        disponibles: 13,
        porChofer: <String, int>{'A': 5, 'B': 5},
        sinAsignar: 3,
        tope: 5,
      ),
      isNotEmpty,
    );
    expect(avisoDesbalance(<String, int>{'A': 7, 'B': 6}), isNull);
    expect(avisoDesbalance(<String, int>{'A': 8, 'B': 5}), isNotNull);
  });

  testWidgets('no permite más choferes que puntos', (tester) async {
    await _abrir(tester, puntos: 2);
    await _marcar(tester, 'Chofer 1');
    await _marcar(tester, 'Chofer 2');

    expect(find.text('No quedan puntos para otro chofer'), findsOneWidget);
    await _marcar(tester, 'Chofer 3');
    expect(find.text('Confirmar y crear 2 rutas'), findsOneWidget);
  });

  testWidgets('el tope insuficiente impide confirmar', (tester) async {
    await _abrir(tester, puntos: 5);
    await _marcar(tester, 'Chofer 1');
    expect(_puedeConfirmar(tester), isTrue);

    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Opciones avanzadas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '3');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.text('1 chofer × 3 = 3; hay 5 puntos: faltan 2 por asignar.'),
      findsOneWidget,
    );
    expect(_puedeConfirmar(tester), isFalse);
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
    await tester.binding.setSurfaceSize(const Size(1400, 2000));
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

  testWidgets('leyenda con «Sin asignar», recorrido pendiente y ajustar tope', (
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

    await tester.tap(find.text('Opciones avanzadas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Sin asignar (1)'), findsOneWidget);

    await tester.tap(find.text('Ajustar tope a 3'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Sin asignar (0)'), findsOneWidget);
    expect(find.textContaining('Ajustar tope'), findsNothing);
    expect(_puedeConfirmar(tester), isTrue);
  });

  test('el tope mínimo alcanza para todos los puntos', () {
    expect(topeMinimo(puntos: 13, choferes: 2), 7);
    expect(topeMinimo(puntos: 12, choferes: 3), 4);
  });

  test('con orígenes conocidos cada chofer recibe la zona cercana', () {
    final grupos = repartir(
      _puntos(8),
      2,
      origenes: const <GeoPunto?>[
        GeoPunto(-38.771, -72.6),
        GeoPunto(-38.711, -72.6),
      ],
    );

    expect(grupos.rutas[0].every((p) => p.id.isOdd), isTrue);
    expect(grupos.rutas[1].every((p) => p.id.isEven), isTrue);
  });
}
