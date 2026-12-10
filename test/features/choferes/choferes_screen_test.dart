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
      // El botón siempre dice "Licencia" y comparte color e ícono con el chip "En revisión".
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Licencia'), findsOneWidget);
      expect(find.text('Revisar PDF'), findsNothing);
      expect(find.byIcon(Icons.hourglass_top), findsNWidgets(2));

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
    await tester.enterText(campos.at(4), 'Zorro-Azul-4821');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(log.bodies.single, <String, Object?>{
      'nombre': 'Ana Rojas',
      'licencia_clase': null,
      'telefono': null,
      'email': 'ana@ecoruta.test',
      'password': 'Zorro-Azul-4821',
      'debe_cambiar_password': true,
      'rut': '12.345.678-5',
    });
  });

  testWidgets('genera una contraseña segura y permite no pedir el cambio', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Choferes', (metodo, _) {
      if (metodo == 'POST') {
        return jsonResponse(<String, Object?>{'data': _chofer()}, 201);
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    });

    await tester.tap(find.text('Nuevo chofer'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Ana Rojas');
    await tester.enterText(campos.at(1), '12.345.678-5');
    await tester.enterText(campos.at(3), 'ana@ecoruta.test');
    expect(find.text('Pedir que la cambie al primer ingreso'), findsOneWidget);
    await tester.ensureVisible(find.text('Generarla'));
    await tester.tap(find.text('Generarla'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Pedir que la cambie al primer ingreso'),
    );
    await tester.tap(find.text('Pedir que la cambie al primer ingreso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final cuerpo = log.bodies.single;
    expect((cuerpo['password']! as String).length, 12);
    // Sin elegir clase, la licencia queda pendiente.
    expect(cuerpo['licencia_clase'], isNull);
    expect(cuerpo['debe_cambiar_password'], false);
  });

  testWidgets('restablece la contraseña tras confirmar y la muestra una vez', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Choferes', (metodo, _) {
      if (metodo == 'POST') {
        return jsonResponse(<String, Object?>{
          'password': 'Temporal1234abcd',
          'debe_cambiar_password': true,
        });
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_chofer()],
      });
    });

    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restablecer contraseña'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('se cerrarán sus sesiones abiertas'),
      findsOneWidget,
    );
    await tester.tap(find.text('Restablecer'));
    await tester.pumpAndSettle();

    expect(find.text('Temporal1234abcd'), findsOneWidget);
    expect(find.text('Copiar'), findsOneWidget);
    expect(
      log.lines.any((String l) => l.contains('restablecer-password')),
      isTrue,
    );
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

    expect(find.text('Mínimo 10 caracteres'), findsOneWidget);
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

      // El diálogo centra sus botones y mantiene un ancho compacto.
      final dialogo = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect(dialogo.actionsAlignment, MainAxisAlignment.center);
      expect(dialogo.actionsOverflowAlignment, OverflowBarAlignment.center);
      final cajaDialogo = tester.getSize(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(cajaDialogo.width, lessThanOrEqualTo(520));

      // Sin elegir "Otro" no aparece campo de texto libre.
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('DELETE /choferes/7'));
      expect(log.bodies.last, <String, Object?>{'motivo': 'Licencia médica'});
    },
  );

  testWidgets(
    'desactivar un chofer eligiendo Otro exige motivo personalizado',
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
    },
  );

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

      expect(
        find.text('Motivo desactivación: Licencia médica'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reactivar').last);
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/reactivar'));
    },
  );

  testWidgets(
    'un chofer inactivo se anonimiza con motivo y confirmación escrita',
    (tester) async {
      var anonimizado = false;
      final log = await pumpAdminSection(tester, 'Choferes', (metodo, ruta) {
        if (ruta == '/choferes/7/anonimizar' && metodo == 'POST') {
          anonimizado = true;
          return jsonResponse(<String, Object?>{
            'data': _chofer(activo: false),
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              ..._chofer(activo: false, disponible: false),
              if (anonimizado) 'nombre': 'Chofer anonimizado',
              if (anonimizado) 'anonimizado_en': '2026-12-10T12:00:00Z',
            },
          ],
        });
      });

      await tester.tap(find.byTooltip('Más acciones Pedro Soto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anonimizar datos'));
      await tester.pumpAndSettle();

      final boton = find.widgetWithText(FilledButton, 'Anonimizar');
      expect(tester.widget<FilledButton>(boton).onPressed, isNull);
      await tester.enterText(find.byType(TextField).last, 'ANONIMIZAR');
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/anonimizar'));
      expect(find.text('Chofer anonimizado'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Reactivar'), findsNothing);
      expect(find.byTooltip('Más acciones Chofer anonimizado'), findsNothing);
    },
  );

  testWidgets(
    'muestra los 4 estados de licencia con su texto, ícono y botón siempre rotulado Licencia',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Choferes',
        (_, _) => jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              ..._chofer(),
              'id': 1,
              'nombre': 'Sin Archivo',
              'licencia': <String, Object?>{
                'estado': 'pendiente',
                'tiene_archivo': false,
              },
            },
            <String, Object?>{
              ..._chofer(),
              'id': 2,
              'nombre': 'En Revision',
              'licencia': <String, Object?>{
                'estado': 'pendiente',
                'tiene_archivo': true,
              },
            },
            <String, Object?>{
              ..._chofer(),
              'id': 3,
              'nombre': 'Ya Verificada',
              'licencia': <String, Object?>{
                'estado': 'verificada',
                'tiene_archivo': true,
              },
            },
            <String, Object?>{
              ..._chofer(),
              'id': 4,
              'nombre': 'Fue Rechazada',
              'licencia': <String, Object?>{
                'estado': 'rechazada',
                'tiene_archivo': false,
                'motivo_rechazo': 'Documento ilegible',
              },
            },
          ],
        }),
        size: const Size(1400, 1200),
      );

      expect(find.text('Sin PDF'), findsOneWidget);
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('Verificada'), findsOneWidget);
      expect(find.text('Rechazada'), findsOneWidget);

      expect(find.byIcon(Icons.upload_file), findsNWidgets(2));
      expect(find.byIcon(Icons.hourglass_top), findsNWidgets(2));
      expect(find.byIcon(Icons.verified), findsNWidgets(2));
      expect(find.byIcon(Icons.gpp_bad), findsNWidgets(2));

      expect(find.widgetWithText(FilledButton, 'Licencia'), findsNWidgets(4));
      expect(find.text('Revisar PDF'), findsNothing);
    },
  );
}
