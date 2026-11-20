import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_camion_icon.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_card_grid.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _camion({
  int id = 1,
  String patente = 'AA1111',
  String estado = 'disponible',
}) => <String, Object?>{
  'id': id,
  'patente': patente,
  'marca': 'Hino',
  'modelo': '500',
  'anio': 2021,
  'capacidad_kg': '8000.00',
  'estado_operativo': estado,
  'chofer_actual': <String, Object?>{'id': 5, 'nombre': 'Pedro Soto'},
};

void main() {
  test('la grilla responsiva cambia de columnas en 680 y 1100 px', () {
    expect(EcoCardGrid.columnasPara(360), 1);
    expect(EcoCardGrid.columnasPara(679), 1);
    expect(EcoCardGrid.columnasPara(680), 2);
    expect(EcoCardGrid.columnasPara(1099), 2);
    expect(EcoCardGrid.columnasPara(1100), 3);
    expect(EcoCardGrid.columnasPara(1400), 3);
  });

  testWidgets(
    'lista los camiones en tarjeta estructurada con ilustración fija e interruptor único',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Camiones',
        (_, _) => jsonResponse(<String, Object?>{
          'data': <Object?>[_camion()],
        }),
      );

      expect(find.byType(EcoCamionIcon), findsOneWidget);
      expect(find.text('AA1111'), findsOneWidget);
      expect(find.text('Hino 500'), findsOneWidget);
      expect(find.text('Año 2021'), findsOneWidget);
      expect(find.text('Disponible'), findsOneWidget);
      expect(find.text('8000 kg'), findsOneWidget);
      expect(find.text('Pedro Soto'), findsOneWidget);

      // Solo el Switch controla activación/desactivación (sin ícono tachado).
      final interruptor = tester.widget<Switch>(find.byType(Switch));
      expect(interruptor.value, isTrue);
      expect(find.byIcon(Icons.block), findsNothing);
    },
  );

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

  testWidgets(
    'apagar el interruptor de un camión en ruta muestra el rechazo del backend',
    (tester) async {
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
    },
  );

  testWidgets(
    'encender el interruptor de un camión inactivo lo reactiva como disponible vía PUT',
    (tester) async {
      var estado = 'inactivo';
      final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
        if (metodo == 'PUT') {
          estado = 'disponible';
          return jsonResponse(<String, Object?>{
            'data': _camion(estado: estado),
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_camion(estado: estado)],
        });
      });

      final interruptorAntes = tester.widget<Switch>(find.byType(Switch));
      expect(interruptorAntes.value, isFalse);

      await tester.tap(find.byTooltip('Reactivar AA1111'));
      await tester.pumpAndSettle();
      expect(find.text('Reactivar camión'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('PUT /camiones/1'));
      expect(log.bodies.last, <String, Object?>{
        'estado_operativo': 'disponible',
      });
      final interruptorDespues = tester.widget<Switch>(find.byType(Switch));
      expect(interruptorDespues.value, isTrue);
    },
  );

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
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Pedro Soto'),
      ),
    );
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
