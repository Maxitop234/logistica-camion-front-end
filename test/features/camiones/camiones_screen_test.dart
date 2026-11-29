import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_camion_icon.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_card_grid.dart';
import 'package:logistica_camion_front_end/features/camiones/domain/arriendo.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _camion({
  int id = 1,
  String patente = 'AA1111',
  String estado = 'disponible',
  String? motivoDesactivacion,
  double? rendimientoKmL,
  int? arriendoMonto,
  String arriendoPeriodo = 'dia',
}) => <String, Object?>{
  'id': id,
  'patente': patente,
  'marca': 'Hino',
  'modelo': '500',
  'anio': 2021,
  'capacidad_kg': '8000.00',
  'rendimiento_km_l': rendimientoKmL,
  'arriendo_monto': arriendoMonto,
  'arriendo_periodo': arriendoPeriodo,
  'estado_operativo': estado,
  'motivo_desactivacion': motivoDesactivacion,
  'chofer_actual': <String, Object?>{'id': 5, 'nombre': 'Pedro Soto'},
};

void main() {
  test('el equivalente diario usa los días del mes', () {
    final febrero = DateTime(2026, 2, 10);
    expect(PeriodoArriendo.dia.costoDiario(95000, febrero), 95000);
    expect(PeriodoArriendo.semana.costoDiario(700000, febrero), 100000);
    expect(PeriodoArriendo.mes.costoDiario(2800000, febrero), 100000);
    expect(
      PeriodoArriendo.mes.costoDiario(3100000, DateTime(2026, 12, 5)),
      100000,
    );
    expect(pesos(1900000), '\$1.900.000');
  });

  test('la grilla responsiva cambia de columnas en 680 y 1100 px', () {
    expect(EcoCardGrid.columnasPara(360), 1);
    expect(EcoCardGrid.columnasPara(679), 1);
    expect(EcoCardGrid.columnasPara(680), 2);
    expect(EcoCardGrid.columnasPara(1099), 2);
    expect(EcoCardGrid.columnasPara(1100), 3);
    expect(EcoCardGrid.columnasPara(1400), 3);
  });

  testWidgets(
    'lista los camiones con píldora Disponible que alterna disponible ↔ mantenimiento',
    (tester) async {
      var estado = 'disponible';
      final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
        if (metodo == 'PUT') {
          estado = estado == 'disponible' ? 'mantenimiento' : 'disponible';
          return jsonResponse(<String, Object?>{
            'data': _camion(estado: estado),
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_camion(estado: estado)],
        });
      });

      expect(find.byType(EcoCamionIcon), findsOneWidget);
      expect(find.text('AA1111'), findsOneWidget);
      expect(find.text('Hino 500'), findsOneWidget);
      expect(find.text('Año 2021'), findsOneWidget);
      expect(find.text('8000 kg'), findsOneWidget);
      expect(find.text('Pedro Soto'), findsOneWidget);

      final interruptor = tester.widget<Switch>(find.byType(Switch));
      expect(interruptor.value, isTrue);

      await tester.tap(find.byTooltip('Disponibilidad AA1111'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('PUT /camiones/1'));
      expect(log.bodies.last, <String, Object?>{
        'estado_operativo': 'mantenimiento',
      });
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.text('Mantenimiento'), findsOneWidget);
    },
  );

  testWidgets('bloquea la píldora Disponible cuando el camión está en ruta', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Camiones',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[_camion(estado: 'en_ruta')],
      }),
    );

    final interruptor = tester.widget<Switch>(find.byType(Switch));
    expect(interruptor.onChanged, isNull);
    expect(find.text('Bloqueado en ruta'), findsOneWidget);
  });

  testWidgets('crea un camión enviando los datos al backend', (tester) async {
    var creado = false;
    final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
      if (metodo == 'POST') {
        creado = true;
        return jsonResponse(<String, Object?>{
          'data': _camion(
            patente: 'ZZ9999',
            rendimientoKmL: 4.5,
            arriendoMonto: 95000,
          ),
        }, 201);
      }
      return jsonResponse(<String, Object?>{
        'data': creado
            ? <Object?>[
                _camion(
                  patente: 'ZZ9999',
                  rendimientoKmL: 4.5,
                  arriendoMonto: 95000,
                ),
              ]
            : <Object?>[],
      });
    });

    await tester.tap(find.text('Nuevo camión'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'zz9999');
    await tester.enterText(campos.at(1), 'Isuzu');
    await tester.enterText(campos.at(2), 'NPR');
    await tester.enterText(campos.at(3), '2020');
    await tester.enterText(campos.at(4), '5500,5');
    await tester.enterText(campos.at(5), '4,5');
    await tester.enterText(campos.at(6), '95000');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /camiones'));
    expect(log.bodies.single, <String, Object?>{
      'patente': 'zz9999',
      'marca': 'Isuzu',
      'modelo': 'NPR',
      'anio': 2020,
      'capacidad_kg': 5500.5,
      'rendimiento_km_l': 4.5,
      'arrendado': true,
      'arriendo_monto': 95000,
      'arriendo_periodo': 'dia',
    });
    expect(find.text('Guardar'), findsNothing);
    expect(find.text('4.5 km/L'), findsOneWidget);
    expect(find.text('Sí · \$95.000/día'), findsOneWidget);
  });

  testWidgets('«Capacidad y arriendo» aplica solo a los camiones marcados', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Camiones', (metodo, _) {
      if (metodo == 'PATCH') {
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[
          _camion(),
          <String, Object?>{..._camion(patente: 'BB2222'), 'id': 2},
        ],
      });
    });

    await tester.tap(find.text('Capacidad y arriendo'));
    await tester.pumpAndSettle();
    expect(find.text('Camiones (2 de 2)'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '3500');
    await tester.ensureVisible(find.textContaining('BB2222 ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('BB2222 ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('PATCH /camiones/masivo'));
    expect(log.bodies.single, <String, Object?>{
      'camion_ids': <Object?>[1],
      'capacidad_kg': 3500.0,
    });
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
    'dar de baja un camión desde el menú soporta motivo predeterminado y Otro y muestra rechazo si está en ruta',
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

      await tester.tap(find.byTooltip('Más acciones AA1111'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dar de baja'));
      await tester.pumpAndSettle();

      // Por defecto no hay campo libre hasta seleccionar "Otro".
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Venta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Otro').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Falla mecánica');
      await tester.tap(find.widgetWithText(FilledButton, 'Dar de baja'));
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
    'camión inactivo muestra motivo de baja, píldora deshabilitada y botón directo Reactivar',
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
          'data': <Object?>[
            _camion(
              estado: estado,
              motivoDesactivacion: estado == 'inactivo' ? 'Venta' : null,
            ),
          ],
        });
      });

      expect(find.text('Motivo de baja: Venta'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar'));
      await tester.pumpAndSettle();
      expect(find.text('Reactivar camión'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar').last);
      await tester.pumpAndSettle();

      expect(log.lines, contains('PUT /camiones/1'));
      expect(log.bodies.last, <String, Object?>{
        'estado_operativo': 'disponible',
      });
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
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
    expect(find.text('Datos del vehículo'), findsOneWidget);
    expect(find.text('Asignación'), findsOneWidget);
    final selectorChofer = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Pedro Soto'),
    );
    await tester.ensureVisible(selectorChofer);
    await tester.pumpAndSettle();
    await tester.tap(selectorChofer);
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
