import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_chofer_avatar.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _chofer({
  bool activo = true,
  bool disponible = true,
  Map<String, Object?>? avatar,
  Map<String, Object?>? licencia,
}) => <String, Object?>{
  'id': 7,
  'user_id': 9,
  'email': 'pedro@ecoruta.test',
  'is_active': activo,
  'nombre': 'Pedro Soto',
  'telefono': '+56912345678',
  'licencia_clase': 'A4',
  'disponible': disponible,
  'camion_actual': <String, Object?>{'id': 1, 'patente': 'AA1111'},
  'avatar': ?avatar,
  'licencia': ?licencia,
};

void main() {
  testWidgets(
    'lista los choferes con avatar, píldora Disponible y estado visual de PDF por revisar',
    (tester) async {
      var disponible = true;
      final log = await pumpAdminSection(tester, 'Choferes', (metodo, _) {
        if (metodo == 'PUT') {
          disponible = !disponible;
          return jsonResponse(<String, Object?>{
            'data': _chofer(disponible: disponible),
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            _chofer(
              disponible: disponible,
              avatar: <String, Object?>{
                'peinado': 'ondas',
                'color_pelo': 'rubio',
                'tono_piel': 'moreno',
                'lentes': true,
              },
              licencia: <String, Object?>{
                'estado': 'pendiente',
                'tiene_archivo': true,
                'archivo_nombre': 'hoja_vida.pdf',
              },
            ),
          ],
        });
      });

      expect(find.text('Pedro Soto'), findsOneWidget);
      expect(find.text('pedro@ecoruta.test'), findsOneWidget);
      expect(find.text('Licencia A4'), findsOneWidget);
      expect(find.text('AA1111'), findsOneWidget);
      // PDF subido por revisar destaca el botón Revisar PDF como FilledButton.
      expect(find.widgetWithText(FilledButton, 'Revisar PDF'), findsOneWidget);
      expect(find.byIcon(Icons.find_in_page_outlined), findsWidgets);

      final avatarWidget = tester.widget<EcoChoferAvatar>(
        find.byType(EcoChoferAvatar),
      );
      expect(avatarWidget.config.peinado, 'ondas');
      expect(avatarWidget.config.lentes, isTrue);

      // La píldora alterna disponibilidad (PUT /choferes/7).
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.byTooltip('Disponibilidad Pedro Soto'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('PUT /choferes/7'));
      expect(log.bodies.last, <String, Object?>{'disponible': false});
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    },
  );

  testWidgets('crea un chofer con rut, correo y contraseña', (tester) async {
    final log = await pumpAdminSection(tester, 'Choferes', (metodo, _) {
      if (metodo == 'POST') {
        return jsonResponse(<String, Object?>{'data': _chofer()}, 201);
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    });

    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    expect(find.text('Datos personales'), findsOneWidget);
    expect(find.text('Cuenta y licencia'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Ana Rojas');
    await tester.enterText(campos.at(1), '12.345.678-5');
    // campos.at(2) es Teléfono (opcional).
    await tester.enterText(campos.at(3), 'ana@ecoruta.test');
    await tester.enterText(campos.at(4), 'password123');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(log.bodies.single, <String, Object?>{
      'nombre': 'Ana Rojas',
      'licencia_clase': 'A4',
      'telefono': null,
      'email': 'ana@ecoruta.test',
      'password': 'password123',
      'rut': '12.345.678-5',
    });
  });

  testWidgets('valida la contraseña mínima antes de llamar a la API', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'Choferes',
      (_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
    );

    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Ana Rojas');
    await tester.enterText(campos.at(1), '12.345.678-5');
    await tester.enterText(campos.at(3), 'ana@ecoruta.test');
    await tester.enterText(campos.at(4), 'corta');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Mínimo 8 caracteres'), findsOneWidget);
    expect(log.lines.where((String l) => l.startsWith('POST')), isEmpty);
  });

  testWidgets(
    'dar de baja desde el menú con motivo predeterminado llama a DELETE',
    (tester) async {
      final log = await pumpAdminSection(
        tester,
        'Choferes',
        (_, _) => jsonResponse(<String, Object?>{
          'data': <Object?>[_chofer()],
        }),
      );

      await tester.tap(find.byTooltip('Más acciones Pedro Soto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dar de baja'));
      await tester.pumpAndSettle();

      // Sin elegir "Otro" no aparece campo de texto libre.
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('DELETE /choferes/7'));
      expect(log.bodies.last, <String, Object?>{'motivo': 'Licencia médica'});
    },
  );

  testWidgets('desactivar un chofer eligiendo Otro exige motivo personalizado', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'Choferes',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[_chofer()],
      }),
    );

    await tester.tap(find.byTooltip('Más acciones Pedro Soto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dar de baja'));
    await tester.pumpAndSettle();

    // Selecciona "Otro" en el selector de motivos.
    await tester.tap(find.text('Licencia médica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Otro').last);
    await tester.pumpAndSettle();

    // Sin motivo no se puede desactivar.
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();
    expect(find.text('Indica el motivo de la desactivación'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'abc');
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe al menos 5 caracteres'), findsOneWidget);
    expect(log.lines.where((String l) => l.startsWith('DELETE')), isEmpty);

    await tester.enterText(
      find.byType(TextFormField),
      '  Reasignación temporal  ',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('DELETE /choferes/7'));
    expect(log.bodies.last, <String, Object?>{
      'motivo': 'Reasignación temporal',
    });
  });

  testWidgets('cancelar la desactivación no llama al backend', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'Choferes',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[_chofer()],
      }),
    );

    await tester.tap(find.byTooltip('Más acciones Pedro Soto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dar de baja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(log.lines.where((String l) => l.startsWith('DELETE')), isEmpty);
  });

  testWidgets(
    'chofer inactivo muestra tarjeta atenuada, Switch deshabilitado y botón directo Reactivar',
    (tester) async {
      final log = await pumpAdminSection(tester, 'Choferes', (metodo, ruta) {
        if (ruta == '/choferes/7/reactivar' && metodo == 'POST') {
          return jsonResponse(<String, Object?>{'data': _chofer(activo: true)});
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              ..._chofer(activo: false, disponible: false),
              'motivo_desactivacion': 'Licencia médica',
            },
          ],
        });
      });

      expect(find.text('Motivo desactivación: Licencia médica'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar').last);
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/reactivar'));
    },
  );
}
