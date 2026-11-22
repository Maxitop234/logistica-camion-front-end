import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

void main() {
  testWidgets(
    'chofer desactivado ve pantalla restringida, solicita reactivación y queda pendiente',
    (tester) async {
      Map<String, Object?>? solicitud;
      String? motivoEnviado;
      final log = <String>[];

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.add('${r.method} $ruta');
        if (ruta == '/auth/login') {
          return jsonResponse(<String, Object?>{
            'token': '1|inactivo',
            'token_type': 'Bearer',
            'role': 'chofer',
            'user': <String, Object?>{
              'id': 9,
              'email': 'pedro@ecoruta.test',
              'role': 'chofer',
              'is_active': false,
              'perfil': <String, Object?>{
                'id': 7,
                'nombre': 'Pedro Soto',
                'motivo_desactivacion': 'Licencia médica',
              },
            },
          });
        }
        if (ruta == '/chofer/solicitud-reactivacion' && r.method == 'POST') {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          motivoEnviado = body['motivo'] as String;
          solicitud = <String, Object?>{
            'id': 20,
            'ciclo_desactivacion': 1,
            'motivo_desactivacion': 'Licencia médica',
            'motivo': motivoEnviado,
            'estado': 'pendiente',
            'created_at': '2026-11-19T16:00:00Z',
          };
          return jsonResponse(<String, Object?>{'data': solicitud}, 201);
        }
        if (ruta == '/chofer/estado-cuenta') {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'is_active': false,
              'motivo_desactivacion': 'Licencia médica',
              'desactivado_en': '2026-11-19T14:00:00Z',
              'puede_solicitar_reactivacion': solicitud == null,
              'solicitud_reactivacion': solicitud,
            },
          });
        }
        return jsonResponse(<String, Object?>{'data': null});
      });

      await pumpApp(tester, client: client, size: const Size(1280, 900));

      // Inicia sesión como chofer desactivado.
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(0), 'pedro@ecoruta.test');
      await tester.enterText(campos.at(1), 'password');
      await tester.tap(find.text('Ingresar'));
      await tester.pumpAndSettle();

      // Ve únicamente la pantalla restringida (sin pestañas operativas).
      expect(find.text('Tu cuenta fue desactivada'), findsOneWidget);
      expect(find.text('Licencia médica'), findsOneWidget);
      expect(find.text('Mi ruta'), findsNothing);
      expect(find.text('Mi licencia'), findsNothing);

      // Valida motivo obligatorio antes de enviar solicitud.
      await tester.tap(find.text('Solicitar reactivación'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Enviar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Indica el motivo de tu solicitud'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'Ya tengo alta médica',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Enviar solicitud'));
      await tester.pumpAndSettle();

      expect(log, contains('POST /chofer/solicitud-reactivacion'));
      expect(motivoEnviado, 'Ya tengo alta médica');
      expect(find.text('Pendiente de revisión'), findsOneWidget);
      expect(find.text('Motivo enviado: Ya tengo alta médica'), findsOneWidget);
      expect(find.text('Solicitar reactivación'), findsNothing);
    },
  );

  testWidgets(
    'solicitud rechazada bloquea nuevas solicitudes y al reactivarse entra a la vista normal',
    (tester) async {
      var activa = false;

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        if (ruta == '/chofer/estado-cuenta') {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'is_active': activa,
              'motivo_desactivacion': activa
                  ? null
                  : 'Suspensión disciplinaria',
              'puede_solicitar_reactivacion': false,
              'solicitud_reactivacion': activa
                  ? null
                  : <String, Object?>{
                      'id': 21,
                      'ciclo_desactivacion': 1,
                      'motivo_desactivacion': 'Suspensión disciplinaria',
                      'motivo': 'Solicito reincorporarme esta semana.',
                      'estado': 'rechazada',
                      'motivo_rechazo': 'La suspensión termina el viernes.',
                    },
            },
          });
        }
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(rutaActivaJson());
        }
        return jsonResponse(<String, Object?>{'data': null});
      });

      await pumpApp(
        tester,
        client: client,
        size: const Size(1280, 900),
        prefs: <String, Object>{
          'auth_token': '1|inactivo',
          'auth_role': 'chofer',
          'auth_email': 'pedro@ecoruta.test',
          'auth_nombre': 'Pedro Soto',
          'auth_is_active': false,
        },
      );

      expect(find.text('Solicitud rechazada'), findsOneWidget);
      expect(
        find.text('Motivo del rechazo: La suspensión termina el viernes.'),
        findsOneWidget,
      );
      expect(find.text('Solicitar reactivación'), findsNothing);

      // El administrador reactiva al chofer y este pulsa "Actualizar estado".
      activa = true;
      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Actualizar estado'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tu cuenta fue desactivada'), findsNothing);
      expect(find.text('Mi ruta'), findsOneWidget);
    },
  );

  testWidgets(
    'notificaciones combinan pendientes y permiten aceptar o rechazar con motivo obligatorio',
    (tester) async {
      final reactivaciones = <Map<String, Object?>>[
        <String, Object?>{
          'id': 20,
          'ciclo_desactivacion': 1,
          'motivo_desactivacion': 'Licencia médica',
          'motivo': 'Alta médica lista',
          'estado': 'pendiente',
          'created_at': '2026-11-19T16:00:00Z',
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto',
            'email': 'pedro@ecoruta.test',
            'licencia_clase': 'A4',
            'is_active': false,
          },
        },
        <String, Object?>{
          'id': 21,
          'ciclo_desactivacion': 1,
          'motivo_desactivacion': 'Vacaciones o permiso',
          'motivo': 'Puedo volver hoy',
          'estado': 'pendiente',
          'created_at': '2026-11-19T15:30:00Z',
          'chofer': <String, Object?>{
            'id': 8,
            'nombre': 'Ana Rojas',
            'email': 'ana@ecoruta.test',
            'licencia_clase': 'A5',
            'is_active': false,
          },
        },
      ];

      final log = await pumpAdminSection(tester, 'Choferes', (metodo, ruta) {
        if (ruta == '/notificaciones/licencias') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[
              <String, Object?>{
                'id': 10,
                'motivo': 'Subí mal el PDF',
                'estado': 'pendiente',
                'chofer': <String, Object?>{
                  'id': 9,
                  'nombre': 'Luis Díaz',
                  'email': 'luis@ecoruta.test',
                  'licencia_clase': 'A4',
                },
              },
            ],
            'meta': <String, Object?>{'pendientes_count': 1},
          });
        }
        if (ruta == '/notificaciones/reactivaciones/20/aprobar' &&
            metodo == 'POST') {
          reactivaciones[0]['estado'] = 'aprobada';
          return jsonResponse(<String, Object?>{'data': reactivaciones[0]});
        }
        if (ruta == '/notificaciones/reactivaciones/21/rechazar' &&
            metodo == 'POST') {
          reactivaciones[1]['estado'] = 'rechazada';
          return jsonResponse(<String, Object?>{'data': reactivaciones[1]});
        }
        if (ruta == '/notificaciones/reactivaciones') {
          final pendientes = reactivaciones
              .where((Map<String, Object?> s) => s['estado'] == 'pendiente')
              .length;
          return jsonResponse(<String, Object?>{
            'data': reactivaciones,
            'meta': <String, Object?>{'pendientes_count': pendientes},
          });
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }, size: const Size(1280, 900));

      // 1 de licencia + 2 de reactivación = 3 pendientes combinados.
      expect(find.byTooltip('Notificaciones (3 pendientes)'), findsOneWidget);
      await tester.tap(find.byTooltip('Notificaciones (3 pendientes)'));
      await tester.pumpAndSettle();

      expect(
        find.text('Motivo de desactivación: Licencia médica'),
        findsOneWidget,
      );
      expect(find.text('Motivo del chofer: Alta médica lista'), findsOneWidget);

      // Aceptar primera reactivación.
      await tester.tap(find.widgetWithText(FilledButton, 'Aceptar').first);
      await tester.pumpAndSettle();
      expect(
        log.lines,
        contains('POST /notificaciones/reactivaciones/20/aprobar'),
      );

      // Rechazar segunda reactivación exige motivo obligatorio.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Rechazar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Indica el motivo del rechazo'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'Tu permiso termina el lunes',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar solicitud'));
      await tester.pumpAndSettle();

      expect(
        log.lines,
        contains('POST /notificaciones/reactivaciones/21/rechazar'),
      );
      expect(log.bodies.last, <String, Object?>{
        'motivo_rechazo': 'Tu permiso termina el lunes',
      });
    },
  );
}
