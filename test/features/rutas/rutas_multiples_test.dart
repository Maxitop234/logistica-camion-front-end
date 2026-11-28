import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/reparto_rutas.dart';
import 'package:logistica_camion_front_end/features/rutas/presentation/rutas_multiples_screen.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _punto(int id) => <String, Object?>{
  'id': id,
  'nombre': 'Punto $id',
  'latitud': -38.73,
  'longitud': -72.6,
  'estado_llenado': 'lleno',
  'porcentaje_llenado': 95,
};

final Map<String, Object?> _propuesta = <String, Object?>{
  'rutas': <Object?>[
    <String, Object?>{
      'chofer_id': 1,
      'chofer': 'Chofer Uno',
      'camion_id': 1,
      'patente': 'AA1111',
      'puntos': <Object?>[_punto(1), _punto(2)],
    },
    <String, Object?>{
      'chofer_id': 2,
      'chofer': 'Chofer Dos',
      'camion_id': 2,
      'patente': 'BB2222',
      'puntos': <Object?>[_punto(3)],
    },
  ],
  'sin_asignar': <Object?>[_punto(4)],
};

void main() {
  test('mover puntos nunca los duplica y omite rutas vacías', () {
    final reparto = Reparto.fromJson(_propuesta);
    final tercero = reparto.rutas[1].puntos.single;

    final movido = reparto.mover(tercero, 0);
    expect(movido.rutas[0].puntos.map((p) => p.id), <int>[1, 2, 3]);
    expect(movido.cuerpo(), <Map<String, Object?>>[
      <String, Object?>{
        'chofer_id': 1,
        'camion_id': 1,
        'punto_ids': <int>[1, 2, 3],
      },
    ]);

    final quitado = movido.mover(tercero, null);
    expect(quitado.sinAsignar.map((p) => p.id), <int>[4, 3]);
  });

  testWidgets('elige choferes, revisa la propuesta y recién entonces crea', (
    tester,
  ) async {
    Map<String, Object?> chofer(int id, String nombre) => <String, Object?>{
      'id': id,
      'email': 'c$id@ecoruta.test',
      'is_active': true,
      'nombre': nombre,
      'licencia_clase': null,
      'disponible': true,
      'camion_actual': <String, Object?>{'id': id, 'patente': 'AA111$id'},
    };
    Map<String, Object?> camion(int id) => <String, Object?>{
      'id': id,
      'patente': 'AA111$id',
      'marca': 'M',
      'modelo': 'N',
      'anio': 2020,
      'capacidad_kg': '5000',
      'estado_operativo': 'disponible',
      'chofer_actual': <String, Object?>{'id': id, 'nombre': 'x'},
    };

    final log = await pumpAdminSection(tester, 'Rutas', (metodo, ruta) {
      if (ruta == '/choferes') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[chofer(1, 'Chofer Uno'), chofer(2, 'Chofer Dos')],
        });
      }
      if (ruta == '/camiones') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[camion(1), camion(2)],
        });
      }
      if (ruta == '/rutas/multiples/previsualizar') {
        return jsonResponse(<String, Object?>{'data': _propuesta});
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]}, 200);
    });

    await tester.ensureVisible(find.text('Generar rutas para varios choferes'));
    await tester.tap(find.text('Generar rutas para varios choferes'));
    await tester.pumpAndSettle();
    expect(find.byType(RutasMultiplesScreen), findsOneWidget);
    await tester.tap(find.text('Chofer Uno'));
    await tester.tap(find.text('Chofer Dos'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver propuesta'));
    await tester.tap(find.text('Ver propuesta'));
    await tester.pumpAndSettle();

    expect(find.text('Puntos sin ruta (1)'), findsOneWidget);
    expect(log.lines, isNot(contains('POST /rutas/multiples')));

    await tester.ensureVisible(find.text('Crear 2 ruta(s)'));
    await tester.tap(find.text('Crear 2 ruta(s)'));
    await tester.pumpAndSettle();
    expect(log.lines, contains('POST /rutas/multiples'));
    expect(log.bodies.last['rutas'], hasLength(2));
  });
}
