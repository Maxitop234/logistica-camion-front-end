import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _camion({String estado = 'disponible'}) =>
    <String, Object?>{
      'id': 1,
      'patente': 'AA1111',
      'marca': 'Hino',
      'modelo': '500',
      'anio': 2021,
      'capacidad_kg': '8000.00',
      'estado_operativo': estado,
      'chofer_actual': <String, Object?>{'id': 5, 'nombre': 'Pedro Soto'},
    };

void main() {
  testWidgets('lista los camiones con su chofer y estado', (tester) async {
    await pumpAdminSection(
      tester,
      'Camiones',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[_camion()],
      }),
    );

    expect(find.textContaining('AA1111 · Hino 500 (2021)'), findsOneWidget);
    expect(find.textContaining('Chofer: Pedro Soto'), findsOneWidget);
  });

  testWidgets('crea un camión enviando los datos al backend', (tester) async {
    final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
      if (metodo == 'POST') {
        return jsonResponse(<String, Object?>{'data': _camion()}, 201);
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    });

    await tester.tap(find.text('Nuevo camión'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'zz9999');
    await tester.enterText(campos.at(1), 'Isuzu');
    await tester.enterText(campos.at(2), 'NPR');
    await tester.enterText(campos.at(3), '2020');
    await tester.enterText(campos.at(4), '5500,5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /camiones'));
    expect(log.bodies.single, <String, Object?>{
      'patente': 'zz9999',
      'marca': 'Isuzu',
      'modelo': 'NPR',
      'anio': 2020,
      'capacidad_kg': 5500.5,
    });
    expect(find.text('Guardar'), findsNothing);
  });

  testWidgets('muestra el error de validación del backend en el formulario', (
    tester,
  ) async {
    await pumpAdminSection(tester, 'Camiones', (metodo, _) {
      if (metodo == 'POST') {
        return jsonResponse(<String, Object?>{
          'message': 'x',
          'errors': <String, Object?>{
            'patente': <String>['The patente has already been taken.'],
          },
        }, 422);
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    });

    await tester.tap(find.text('Nuevo camión'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'AA1111');
    await tester.enterText(campos.at(1), 'Hino');
    await tester.enterText(campos.at(2), '500');
    await tester.enterText(campos.at(3), '2021');
    await tester.enterText(campos.at(4), '8000');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('The patente has already been taken.'), findsOneWidget);
    expect(find.text('Guardar'), findsOneWidget);
  });

  testWidgets('desactivar un camión en ruta muestra el rechazo del backend', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
      if (metodo == 'DELETE') {
        return jsonResponse(<String, Object?>{
          'message': 'No se puede desactivar un camión en ruta.',
        }, 409);
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_camion(estado: 'en_ruta')],
      });
    });

    await tester.tap(find.byTooltip('Desactivar AA1111'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Falla mecánica');
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('DELETE /camiones/1'));
    expect(log.bodies.last, <String, Object?>{'motivo': 'Falla mecánica'});
    expect(
      find.text('No se puede desactivar un camión en ruta.'),
      findsOneWidget,
    );
  });

  testWidgets('al editar solo ofrece choferes sin camión o el del camión', (
    tester,
  ) async {
    Map<String, Object?> chofer(int id, String nombre, Object? camion) =>
        <String, Object?>{
          'id': id,
          'email': 'c$id@ecoruta.test',
          'is_active': true,
          'nombre': nombre,
          'licencia_clase': 'A4',
          'disponible': true,
          'camion_actual': camion,
        };
    final log = await pumpAdminSection(tester, 'Camiones', (metodo, ruta) {
      if (ruta.startsWith('/choferes')) {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            chofer(5, 'Pedro Soto', <String, Object?>{
              'id': 1,
              'patente': 'AA1111',
            }),
            chofer(6, 'Camila Rojas', <String, Object?>{
              'id': 2,
              'patente': 'BB2222',
            }),
            chofer(7, 'Luis Muñoz', null),
          ],
        });
      }
      if (metodo == 'PUT') {
        return jsonResponse(<String, Object?>{'data': _camion()});
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_camion()],
      });
    });

    await tester.tap(find.byTooltip('Editar AA1111'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pedro Soto'));
    await tester.pumpAndSettle();

    // Camila ya maneja otro camión: no aparece.
    expect(find.text('Camila Rojas'), findsNothing);
    expect(find.text('Luis Muñoz'), findsOneWidget);
    expect(find.text('Sin asignar'), findsOneWidget);

    await tester.tap(find.text('Luis Muñoz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('PUT /camiones/1'));
    expect(log.bodies.last['chofer_actual_id'], 7);
  });
}
