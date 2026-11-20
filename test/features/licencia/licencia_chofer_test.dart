import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_pdf_viewer.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

final Uint8List _pdfEjemplo = Uint8List.fromList(
  utf8.encode('%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\n%%EOF\n'),
);

Map<String, Object?> _licenciaJson({
  String estado = 'pendiente',
  bool tieneArchivo = false,
  String? archivoNombre,
  bool borradoHabilitado = false,
  Map<String, Object?>? ultimaSolicitud,
  Map<String, Object?>? verificadaPor,
  String? motivoRechazo,
  Map<String, Object?>? rechazadaPor,
}) => <String, Object?>{
  'estado': estado,
  'tiene_archivo': tieneArchivo,
  'archivo_nombre': archivoNombre,
  'subida_en': tieneArchivo ? '2026-11-19T15:00:00Z' : null,
  'verificada_en': estado == 'verificada' ? '2026-11-19T16:00:00Z' : null,
  'verificada_por': verificadaPor,
  'motivo_rechazo': motivoRechazo,
  'rechazada_en': estado == 'rechazada' ? '2026-11-20T15:00:00Z' : null,
  'rechazada_por': rechazadaPor,
  'borrado_habilitado': borradoHabilitado,
  'puede_subir': !tieneArchivo && estado != 'verificada',
  'bloqueada': tieneArchivo && !borradoHabilitado,
  'ultima_solicitud': ultimaSolicitud,
};

Map<String, Object?> _choferConLicencia(Map<String, Object?> licencia) =>
    <String, Object?>{
      'id': 7,
      'user_id': 9,
      'email': 'pedro@ecoruta.test',
      'is_active': true,
      'nombre': 'Pedro Soto',
      'telefono': '+56912345678',
      'licencia_clase': 'A4',
      'disponible': true,
      'camion_actual': <String, Object?>{'id': 1, 'patente': 'AA1111'},
      'licencia': licencia,
    };

Future<void> _abrirMiLicencia(
  WidgetTester tester, {
  required http.Client client,
  List<Override> overrides = const <Override>[],
}) async {
  await pumpApp(
    tester,
    client: client,
    size: const Size(1280, 900),
    overrides: overrides,
    prefs: <String, Object>{
      'auth_token': '1|abc',
      'auth_role': 'chofer',
      'auth_email': 'pedro@ecoruta.test',
      'auth_nombre': 'Pedro Soto',
    },
  );
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationRail),
      matching: find.text('Mi licencia'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'chofer selecciona PDF, ve vista previa obligatoria, pasa doble confirmación y queda bloqueado',
    (tester) async {
      var subida = false;
      final log = <String>[];

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.add('${r.method} $ruta');
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(rutaActivaJson());
        }
        if (ruta == '/chofer/licencia' && r.method == 'POST') {
          subida = true;
          return jsonResponse(<String, Object?>{
            'data': _licenciaJson(
              tieneArchivo: true,
              archivoNombre: 'hoja_vida_pedro.pdf',
            ),
          }, 201);
        }
        if (ruta == '/chofer/licencia') {
          return jsonResponse(<String, Object?>{
            'data': _licenciaJson(
              tieneArchivo: subida,
              archivoNombre: subida ? 'hoja_vida_pedro.pdf' : null,
            ),
          });
        }
        return jsonResponse(<String, Object?>{'data': null});
      });

      await _abrirMiLicencia(
        tester,
        client: client,
        overrides: <Override>[
          seleccionarPdfProvider.overrideWithValue(
            () async => PdfSeleccionado(
              nombre: 'hoja_vida_pedro.pdf',
              bytes: _pdfEjemplo,
            ),
          ),
        ],
      );

      expect(find.text('Sin PDF'), findsOneWidget);
      expect(find.text('Subir documento'), findsNothing);

      await tester.tap(find.text('Seleccionar PDF'));
      await tester.pumpAndSettle();

      // Vista previa obligatoria visible antes de subir.
      expect(find.byType(EcoPdfViewer), findsOneWidget);
      expect(find.text('Subir documento'), findsOneWidget);

      // Paso 1 de doble confirmación: botón Continuar deshabilitado sin casilla.
      await tester.tap(find.text('Subir documento'));
      await tester.pumpAndSettle();
      expect(find.text('Revisar antes de subir'), findsOneWidget);
      final continuar = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Continuar'),
      );
      expect(continuar.onPressed, isNull);

      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));
      await tester.pumpAndSettle();

      // Paso 2 de doble confirmación.
      expect(find.text('Confirmación final'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Confirmar subida definitiva'),
      );
      await tester.pumpAndSettle();

      expect(log, contains('POST /chofer/licencia'));
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('Ver mi documento'), findsOneWidget);
      expect(find.text('Eliminar documento'), findsOneWidget);
    },
  );

  testWidgets(
    'chofer solicita habilitación de borrado con motivo, bloquea duplicados y elimina cuando se habilita',
    (tester) async {
      var borradoHabilitado = false;
      var tieneArchivo = true;
      Map<String, Object?>? ultimaSolicitud;
      final log = <String>[];
      String? motivoEnviado;

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.add('${r.method} $ruta');
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(rutaActivaJson());
        }
        if (ruta == '/chofer/licencia/solicitud-borrado' &&
            r.method == 'POST') {
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          motivoEnviado = body['motivo'] as String;
          ultimaSolicitud = <String, Object?>{
            'id': 10,
            'motivo': motivoEnviado,
            'estado': 'pendiente',
            'created_at': '2026-11-19T15:30:00Z',
          };
          return jsonResponse(<String, Object?>{'data': ultimaSolicitud}, 201);
        }
        if (ruta == '/chofer/licencia' && r.method == 'DELETE') {
          tieneArchivo = false;
          borradoHabilitado = false;
          return jsonResponse(<String, Object?>{'data': _licenciaJson()});
        }
        if (ruta == '/chofer/licencia') {
          return jsonResponse(<String, Object?>{
            'data': _licenciaJson(
              tieneArchivo: tieneArchivo,
              archivoNombre: tieneArchivo ? 'erroneo.pdf' : null,
              borradoHabilitado: borradoHabilitado,
              ultimaSolicitud: ultimaSolicitud,
            ),
          });
        }
        return jsonResponse(<String, Object?>{'data': null});
      });

      await _abrirMiLicencia(tester, client: client);

      // Al pulsar Eliminar estando bloqueado informa y ofrece enviar solicitud.
      await tester.tap(find.text('Eliminar documento'));
      await tester.pumpAndSettle();
      expect(find.text('Borrado deshabilitado por seguridad'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Enviar solicitud'));
      await tester.pumpAndSettle();

      // Valida motivo obligatorio.
      await tester.tap(
        find.widgetWithText(FilledButton, 'Enviar al administrador'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Indica el motivo de la solicitud'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'Subí un archivo equivocado',
      );
      await tester.tap(
        find.widgetWithText(FilledButton, 'Enviar al administrador'),
      );
      await tester.pumpAndSettle();

      expect(log, contains('POST /chofer/licencia/solicitud-borrado'));
      expect(motivoEnviado, 'Subí un archivo equivocado');
      expect(
        find.textContaining('Solicitud de borrado pendiente'),
        findsOneWidget,
      );

      // Segundo toque no permite duplicar solicitud.
      await tester.tap(find.text('Eliminar documento'));
      await tester.pumpAndSettle();
      expect(find.text('Solicitud ya enviada'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Entendido'));
      await tester.pumpAndSettle();

      // Ahora simulamos que el administrador habilitó el borrado y reabrimos.
      borradoHabilitado = true;
      ultimaSolicitud = <String, Object?>{
        'id': 10,
        'motivo': motivoEnviado,
        'estado': 'aprobada',
      };
      await tester.pumpWidget(const SizedBox());
      await _abrirMiLicencia(tester, client: client);

      await tester.tap(find.text('Eliminar documento'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar ahora'));
      await tester.pumpAndSettle();

      expect(log, contains('DELETE /chofer/licencia'));
      expect(find.text('Sin PDF'), findsOneWidget);
      expect(find.text('Seleccionar PDF'), findsOneWidget);
    },
  );

  testWidgets(
    'administrador revisa PDF del chofer, verifica y también puede destrabar una verificada',
    (tester) async {
      var licenciaActual = _licenciaJson(
        tieneArchivo: true,
        archivoNombre: 'hoja_vida_pedro.pdf',
      );

      final log = await pumpAdminSection(tester, 'Choferes', (metodo, ruta) {
        if (ruta == '/notificaciones/licencias') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[],
            'meta': <String, Object?>{'pendientes_count': 0},
          });
        }
        if (ruta == '/choferes/7/licencia/archivo') {
          return http.Response.bytes(
            _pdfEjemplo,
            200,
            headers: <String, String>{
              'content-type': 'application/pdf',
              'content-disposition': 'inline; filename="hoja_vida_pedro.pdf"',
            },
          );
        }
        if (ruta == '/choferes/7/licencia/verificar' && metodo == 'POST') {
          licenciaActual = _licenciaJson(
            estado: 'verificada',
            tieneArchivo: true,
            archivoNombre: 'hoja_vida_pedro.pdf',
            verificadaPor: <String, Object?>{
              'id': 1,
              'nombre': 'Admin Prueba',
              'email': 'admin@ecoruta.test',
            },
          );
          return jsonResponse(<String, Object?>{
            'data': _choferConLicencia(licenciaActual),
          });
        }
        if (ruta == '/choferes/7/licencia/desverificar' && metodo == 'POST') {
          licenciaActual = _licenciaJson(
            estado: 'pendiente',
            tieneArchivo: true,
            archivoNombre: 'hoja_vida_pedro.pdf',
          );
          return jsonResponse(<String, Object?>{
            'data': _choferConLicencia(licenciaActual),
          });
        }
        if (ruta == '/choferes/7/licencia/rechazar' && metodo == 'POST') {
          licenciaActual = _licenciaJson(
            estado: 'rechazada',
            tieneArchivo: false,
            motivoRechazo: 'El documento no es la Hoja de Vida del Conductor',
            rechazadaPor: <String, Object?>{
              'id': 1,
              'nombre': 'Admin Prueba',
              'email': 'admin@ecoruta.test',
            },
          );
          return jsonResponse(<String, Object?>{
            'data': _choferConLicencia(licenciaActual),
          });
        }
        if (ruta == '/choferes/7/licencia' && metodo == 'DELETE') {
          licenciaActual = _licenciaJson();
          return jsonResponse(<String, Object?>{
            'data': _choferConLicencia(licenciaActual),
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_choferConLicencia(licenciaActual)],
        });
      }, size: const Size(1280, 900));

      expect(find.text('Pedro Soto'), findsOneWidget);
      expect(find.text('En revisión'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Licencia'));
      await tester.pumpAndSettle();

      expect(find.text('Licencia · Pedro Soto'), findsOneWidget);
      expect(find.byType(EcoPdfViewer), findsOneWidget);
      expect(log.lines, contains('GET /choferes/7/licencia/archivo'));

      // Verifica licencia.
      await tester.tap(find.text('Marcar como verificada'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Marcar verificada'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/licencia/verificar'));
      expect(find.text('Verificada'), findsOneWidget);

      // Puede quitar verificación sin eliminar el PDF.
      await tester.tap(find.widgetWithText(FilledButton, 'Licencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quitar verificación'));
      await tester.pumpAndSettle();
      final dialogoQuitar = tester.widget<AlertDialog>(
        find.byType(AlertDialog),
      );
      expect(dialogoQuitar.actionsAlignment, MainAxisAlignment.center);
      expect(
        dialogoQuitar.actionsOverflowAlignment,
        OverflowBarAlignment.center,
      );
      expect(find.textContaining('«En revisión»'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(FilledButton, 'Quitar verificación'),
      );
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/licencia/desverificar'));
      expect(find.text('En revisión'), findsOneWidget);

      // Puede rechazar con motivo obligatorio estando En revisión.
      await tester.tap(find.widgetWithText(FilledButton, 'Licencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar'));
      await tester.pumpAndSettle();

      // Motivo obligatorio.
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar rechazo'));
      await tester.pumpAndSettle();
      expect(find.text('Indica el motivo del rechazo'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField),
        'El documento no es la Hoja de Vida del Conductor',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Confirmar rechazo'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /choferes/7/licencia/rechazar'));
      expect(log.bodies.last, <String, Object?>{
        'motivo': 'El documento no es la Hoja de Vida del Conductor',
      });
      expect(find.text('Rechazada'), findsOneWidget);

      // Al reabrir Licencia de un chofer rechazado se muestra el motivo y quién rechazó.
      await tester.tap(find.widgetWithText(FilledButton, 'Licencia'));
      await tester.pumpAndSettle();
      expect(find.text('Licencia rechazada'), findsOneWidget);
      expect(
        find.text('Motivo: El documento no es la Hoja de Vida del Conductor'),
        findsOneWidget,
      );
      expect(find.textContaining('por Admin Prueba'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'chofer ve estado Rechazada en rojo con motivo y al subir nuevo PDF pasa a En revisión',
    (tester) async {
      var rechazada = true;
      final log = <String>[];

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.add('${r.method} $ruta');
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(rutaActivaJson());
        }
        if (ruta == '/chofer/licencia' && r.method == 'POST') {
          rechazada = false;
          return jsonResponse(<String, Object?>{
            'data': _licenciaJson(
              estado: 'pendiente',
              tieneArchivo: true,
              archivoNombre: 'hoja_correcta.pdf',
            ),
          }, 201);
        }
        if (ruta == '/chofer/licencia') {
          return jsonResponse(<String, Object?>{
            'data': rechazada
                ? _licenciaJson(
                    estado: 'rechazada',
                    tieneArchivo: false,
                    motivoRechazo: 'Falta página del Registro Civil',
                  )
                : _licenciaJson(
                    estado: 'pendiente',
                    tieneArchivo: true,
                    archivoNombre: 'hoja_correcta.pdf',
                  ),
          });
        }
        return jsonResponse(<String, Object?>{'data': null});
      });

      await _abrirMiLicencia(
        tester,
        client: client,
        overrides: <Override>[
          seleccionarPdfProvider.overrideWithValue(
            () async => PdfSeleccionado(
              nombre: 'hoja_correcta.pdf',
              bytes: _pdfEjemplo,
            ),
          ),
        ],
      );

      expect(find.text('Rechazada'), findsOneWidget);
      expect(find.byIcon(Icons.gpp_bad), findsWidgets);
      expect(
        find.textContaining(
          'Motivo del rechazo: Falta página del Registro Civil',
        ),
        findsOneWidget,
      );
      expect(find.text('Seleccionar PDF'), findsOneWidget);

      await tester.tap(find.text('Seleccionar PDF'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Subir documento'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Confirmar subida definitiva'),
      );
      await tester.pumpAndSettle();

      expect(log, contains('POST /chofer/licencia'));
      expect(find.text('En revisión'), findsOneWidget);
      expect(find.text('Rechazada'), findsNothing);
    },
  );

  testWidgets(
    'campana del admin avisa PDF por revisar y la campana del chofer permite marcar notificaciones leidas',
    (tester) async {
      var pendienteRevision = true;
      final logAdmin = await pumpAdminSection(tester, 'Choferes', (
        metodo,
        ruta,
      ) {
        if (ruta == '/notificaciones/licencias') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[],
            'pendientes_revision': pendienteRevision
                ? <Object?>[
                    _choferConLicencia(
                      _licenciaJson(
                        tieneArchivo: true,
                        archivoNombre: 'hoja_vida_pedro.pdf',
                      ),
                    ),
                  ]
                : <Object?>[],
            'meta': <String, Object?>{
              'pendientes_count': 0,
              'pendientes_revision_count': pendienteRevision ? 1 : 0,
              'total_pendientes_count': pendienteRevision ? 1 : 0,
            },
          });
        }
        if (ruta == '/choferes/7/licencia/archivo') {
          return http.Response.bytes(
            _pdfEjemplo,
            200,
            headers: <String, String>{
              'content-type': 'application/pdf',
              'content-disposition': 'inline; filename="hoja_vida_pedro.pdf"',
            },
          );
        }
        if (ruta == '/choferes/7/licencia/verificar' && metodo == 'POST') {
          pendienteRevision = false;
          return jsonResponse(<String, Object?>{
            'data': _choferConLicencia(
              _licenciaJson(estado: 'verificada', tieneArchivo: true),
            ),
          });
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }, size: const Size(1280, 900));

      expect(find.byTooltip('Notificaciones (1 pendientes)'), findsOneWidget);
      await tester.tap(find.byTooltip('Notificaciones (1 pendientes)'));
      await tester.pumpAndSettle();

      expect(find.text('Licencias PDF por revisar (1)'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Revisar PDF'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Marcar como verificada'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Marcar verificada'));
      await tester.pumpAndSettle();

      expect(logAdmin.lines, contains('POST /choferes/7/licencia/verificar'));
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notificaciones'), findsOneWidget);

      // Ahora probamos la campana de notificaciones del chofer.
      var leidas = <int>{};
      final logChofer = <String>[];
      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        logChofer.add('${r.method} $ruta');
        if (ruta == '/chofer/notificaciones/101/leer' && r.method == 'POST') {
          leidas.add(101);
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{'id': 101, 'leida': true},
          });
        }
        if (ruta == '/chofer/notificaciones/leer-todas' && r.method == 'POST') {
          leidas = <int>{101, 102};
          return jsonResponse(<String, Object?>{
            'meta': <String, Object?>{'no_leidas_count': 0},
          });
        }
        if (ruta == '/chofer/notificaciones') {
          final items = <Map<String, Object?>>[
            <String, Object?>{
              'id': 101,
              'tipo': 'licencia_verificada',
              'titulo': 'Licencia verificada',
              'mensaje': 'Tu documento fue aprobado.',
              'leida': leidas.contains(101),
              'created_at': '2026-11-20T13:00:00Z',
            },
            <String, Object?>{
              'id': 102,
              'tipo': 'cuenta_reactivada',
              'titulo': 'Cuenta reactivada',
              'mensaje': 'Ya puedes volver a operar.',
              'leida': leidas.contains(102),
              'created_at': '2026-11-20T12:00:00Z',
            },
          ];
          final noLeidas = items.where((i) => i['leida'] == false).length;
          return jsonResponse(<String, Object?>{
            'data': items,
            'meta': <String, Object?>{'no_leidas_count': noLeidas},
          });
        }
        return jsonResponse(rutaActivaJson());
      });

      await tester.pumpWidget(const SizedBox());
      await _abrirMiLicencia(tester, client: client);

      expect(find.byTooltip('Notificaciones (2 sin leer)'), findsOneWidget);
      await tester.tap(find.byTooltip('Notificaciones (2 sin leer)'));
      await tester.pumpAndSettle();

      expect(find.text('Mis notificaciones'), findsOneWidget);
      expect(find.text('Licencia verificada'), findsOneWidget);

      await tester.tap(find.text('Marcar como leída').first);
      await tester.pumpAndSettle();
      expect(logChofer, contains('POST /chofer/notificaciones/101/leer'));

      await tester.tap(find.text('Marcar todas como leídas'));
      await tester.pumpAndSettle();
      expect(logChofer, contains('POST /chofer/notificaciones/leer-todas'));

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notificaciones'), findsOneWidget);
    },
  );

  testWidgets(
    'administrador ve badge de notificaciones y puede aceptar o rechazar solicitudes',
    (tester) async {
      final solicitudes = <Map<String, Object?>>[
        <String, Object?>{
          'id': 10,
          'motivo': 'Subí el PDF incorrecto',
          'estado': 'pendiente',
          'created_at': '2026-11-19T15:00:00Z',
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto',
            'email': 'pedro@ecoruta.test',
            'licencia_clase': 'A4',
            'licencia_estado': 'pendiente',
            'tiene_archivo': true,
          },
        },
        <String, Object?>{
          'id': 11,
          'motivo': 'Quiero cambiar el archivo',
          'estado': 'pendiente',
          'created_at': '2026-11-19T14:00:00Z',
          'chofer': <String, Object?>{
            'id': 8,
            'nombre': 'Ana Rojas',
            'email': 'ana@ecoruta.test',
            'licencia_clase': 'A5',
            'licencia_estado': 'pendiente',
            'tiene_archivo': true,
          },
        },
      ];

      final log = await pumpAdminSection(tester, 'Choferes', (metodo, ruta) {
        if (ruta == '/notificaciones/licencias/10/aprobar' &&
            metodo == 'POST') {
          solicitudes[0]['estado'] = 'aprobada';
          return jsonResponse(<String, Object?>{'data': solicitudes[0]});
        }
        if (ruta == '/notificaciones/licencias/11/rechazar' &&
            metodo == 'POST') {
          solicitudes[1]['estado'] = 'rechazada';
          return jsonResponse(<String, Object?>{'data': solicitudes[1]});
        }
        if (ruta == '/notificaciones/licencias') {
          final pendientes = solicitudes
              .where((Map<String, Object?> s) => s['estado'] == 'pendiente')
              .length;
          return jsonResponse(<String, Object?>{
            'data': solicitudes,
            'meta': <String, Object?>{'pendientes_count': pendientes},
          });
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }, size: const Size(1280, 900));

      // Badge muestra 2 pendientes.
      expect(find.byTooltip('Notificaciones (2 pendientes)'), findsOneWidget);
      await tester.tap(find.byTooltip('Notificaciones (2 pendientes)'));
      await tester.pumpAndSettle();

      expect(find.text('Pedro Soto'), findsOneWidget);
      expect(find.text('Motivo: Subí el PDF incorrecto'), findsOneWidget);

      // Aceptar primera solicitud.
      await tester.tap(find.widgetWithText(FilledButton, 'Aceptar').first);
      await tester.pumpAndSettle();
      expect(log.lines, contains('POST /notificaciones/licencias/10/aprobar'));

      // Rechazar segunda solicitud con observación opcional.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Rechazar').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'El PDF actual es válido');
      await tester.tap(find.widgetWithText(FilledButton, 'Rechazar solicitud'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /notificaciones/licencias/11/rechazar'));
      expect(log.bodies.last, <String, Object?>{
        'respuesta_admin': 'El PDF actual es válido',
      });
    },
  );
}
