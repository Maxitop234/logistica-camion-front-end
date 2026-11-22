import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/abrir_seccion.dart';

import 'package:http/http.dart' as http;

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

Map<String, Object?> _puntoJson({
  int id = 1,
  String nombre = 'Condominio Los Robles',
  int porcentaje = 82,
  String estado = 'alto',
  bool tieneSensor = false,
  String? sensorCodigo,
  List<Object?> lecturas = const <Object?>[],
}) => <String, Object?>{
  'id': id,
  'nombre': nombre,
  'direccion': 'Av. Alemania 1050',
  'tipo_punto': 'condominio',
  'latitud': -38.7365,
  'longitud': -72.602,
  'porcentaje_llenado': porcentaje,
  'estado_llenado': estado,
  'origen_actualizacion': tieneSensor ? 'sensor_iot' : 'manual',
  'altura_contenedor_cm': 120.0,
  'tiene_sensor': tieneSensor,
  'sensor_codigo': sensorCodigo,
  'bateria_voltaje': tieneSensor ? 3.92 : null,
  'activo': true,
  'lecturas': lecturas,
};

void main() {
  testWidgets(
    'admin crea nuevo punto desde el mapa, simula lectura IoT y genera token',
    (tester) async {
      final puntos = <Map<String, Object?>>[_puntoJson()];

      final log = await pumpAdminSection(
        tester,
        'Mapa',
        (String metodo, String ruta) {
          if (metodo == 'GET' && ruta == '/puntos') {
            return jsonResponse(<String, Object?>{'data': puntos});
          }
          if (metodo == 'POST' && ruta == '/puntos') {
            final nuevo = _puntoJson(
              id: 2,
              nombre: 'Condominio Altavista',
              porcentaje: 20,
              estado: 'bajo',
            );
            puntos.add(nuevo);
            return jsonResponse(<String, Object?>{'data': nuevo}, 201);
          }
          if (metodo == 'GET' && ruta == '/puntos/1') {
            return jsonResponse(<String, Object?>{'data': puntos.first});
          }
          if (metodo == 'POST' && ruta == '/puntos/1/simular-lectura') {
            puntos[0] = _puntoJson(
              id: 1,
              porcentaje: 88,
              estado: 'alto',
              tieneSensor: true,
              sensorCodigo: 'ESP32-ROBLES',
              lecturas: <Object?>[
                <String, Object?>{
                  'id': 9,
                  'origen': 'sensor_iot',
                  'distancia_cm': 14.4,
                  'porcentaje_llenado': 88,
                  'estado_llenado': 'alto',
                  'bateria_voltaje': 3.92,
                  'medido_en': '2026-11-20T18:00:00Z',
                },
              ],
            );
            return jsonResponse(<String, Object?>{'data': puntos[0]});
          }
          if (metodo == 'POST' && ruta == '/puntos/1/sensor-token') {
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{
                'token': 'eco_iot_token_secreto_123456',
                'sensor_codigo': 'ESP32-ROBLES',
                'endpoint_iot': '/api/v1/iot/lecturas',
                'ejemplo_payload': <String, Object?>{
                  'distancia_cm': 18.0,
                  'bateria_voltaje': 3.91,
                },
                'punto': puntos[0],
              },
            });
          }
          return jsonResponse(<String, Object?>{});
        },
        size: const Size(1280, 1400),
        prefs: const <String, Object>{'mapa_lista': 'contenedores'},
      );

      // 1. Modo «Nuevo punto» -> Elegir centro -> Crear punto.
      await tester.tap(find.text('Nuevo punto'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Toca cualquier lugar del mapa'),
        findsOneWidget,
      );

      await tester.tap(find.text('Elegir centro'));
      await tester.pumpAndSettle();
      expect(find.text('Nuevo punto de reciclaje'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre del punto'),
        'Condominio Altavista',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dirección o referencia'),
        'Av. Javiera Carrera 890',
      );
      await tester.tap(find.text('Crear punto'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /puntos'));
      expect(find.text('Condominio Altavista'), findsOneWidget);

      // 2. Abrir detalle de punto -> Simular lectura IoT -> Generar token.
      await tester.tap(find.text('Condominio Los Robles'));
      await tester.pumpAndSettle();
      expect(find.text('Simular lectura IoT'), findsOneWidget);

      await tester.tap(find.text('Simular lectura IoT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enviar simulación'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /puntos/1/simular-lectura'));
      expect(find.textContaining('88 %'), findsWidgets);

      await tester.tap(find.text('Rotar token IoT'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rotar token'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /puntos/1/sensor-token'));
      expect(find.text('Token del sensor ESP32'), findsOneWidget);
      expect(find.text('eco_iot_token_secreto_123456'), findsOneWidget);
    },
  );

  testWidgets(
    'chofer propone nuevo punto y consulta detalle en modo solo lectura',
    (tester) async {
      final peticiones = <String>[];
      Map<String, dynamic>? payloadPropuesta;

      await pumpApp(
        tester,
        size: const Size(1200, 1400),
        prefs: const <String, Object>{
          'auth_token': '1|chofer',
          'auth_role': 'chofer',
          'auth_email': 'chofer@ecoruta.test',
          'auth_nombre': 'Pedro Soto',
        },
        client: clientReturning((http.Request r) {
          final ruta = r.url.path.replaceFirst('/api/v1', '');
          peticiones.add('${r.method} $ruta');
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(rutaActivaJson(estado: 'en_curso'));
          }
          if (ruta == '/chofer/puntos') {
            return jsonResponse(<String, Object?>{
              'data': <Object?>[_puntoJson(id: 50, nombre: 'Punto Plaza Sur')],
            });
          }
          if (r.method == 'POST' && ruta == '/chofer/solicitudes-punto') {
            payloadPropuesta = jsonDecode(r.body) as Map<String, dynamic>;
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{'id': 77},
            }, 201);
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      // Botón «Proponer nuevo punto» visible en Mi ruta.
      await abrirSeccion(
        tester,
        'Más acciones',
        visible: 'Proponer nuevo punto',
      );
      await tester.ensureVisible(find.text('Proponer nuevo punto'));
      await tester.tap(find.text('Proponer nuevo punto'));
      await tester.pumpAndSettle();
      expect(find.text('Proponer nuevo punto'), findsWidgets);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre del punto'),
        'Condominio Nuevo Amanecer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dirección o referencia'),
        'Calle Los Castaños 450',
      );
      await tester.tap(find.text('Enviar propuesta'));
      await tester.pumpAndSettle();

      expect(peticiones, contains('POST /chofer/solicitudes-punto'));
      expect(payloadPropuesta?['nombre'], 'Condominio Nuevo Amanecer');
      expect(payloadPropuesta?['direccion'], 'Calle Los Castaños 450');

      // Tocar un marcador de punto en el mapa abre detalle solo lectura.
      final marcador = find.bySemanticsLabel(RegExp('Punto Plaza Sur'));
      expect(marcador, findsOneWidget);
      await tester.tap(marcador);
      await tester.pumpAndSettle();

      expect(find.text('Punto Plaza Sur'), findsOneWidget);
      expect(find.text('Simular lectura IoT'), findsNothing);
      expect(find.text('Editar punto'), findsNothing);
      expect(find.text('Generar token IoT'), findsNothing);
    },
  );

  testWidgets('admin aprueba y rechaza propuestas de puntos desde la campana', (
    tester,
  ) async {
    var estado1 = 'pendiente';
    var estado2 = 'pendiente';

    final log = await pumpAdminSection(tester, 'Mapa', (
      String metodo,
      String ruta,
    ) {
      if (ruta == '/puntos') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_puntoJson()],
        });
      }
      if (ruta == '/notificaciones/puntos') {
        final pendientes =
            (estado1 == 'pendiente' ? 1 : 0) + (estado2 == 'pendiente' ? 1 : 0);
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              'id': 1,
              'nombre': 'Condominio Parque Norte',
              'direccion': 'Av. Rudecindo Ortega 2200',
              'tipo_punto': 'condominio',
              'latitud': -38.719,
              'longitud': -72.581,
              'observacion': '40 departamentos interesados.',
              'estado': estado1,
              'chofer': <String, Object?>{
                'id': 7,
                'nombre': 'Pedro Soto',
                'email': 'pedro@ecoruta.test',
              },
            },
            <String, Object?>{
              'id': 2,
              'nombre': 'Esquina Sin Acceso',
              'direccion': 'Pasaje Estrecho 12',
              'tipo_punto': 'calle',
              'latitud': -38.725,
              'longitud': -72.585,
              'estado': estado2,
              'chofer': <String, Object?>{
                'id': 7,
                'nombre': 'Pedro Soto',
                'email': 'pedro@ecoruta.test',
              },
            },
          ],
          'meta': <String, Object?>{'pendientes_count': pendientes},
        });
      }
      if (metodo == 'POST' && ruta == '/notificaciones/puntos/1/aprobar') {
        estado1 = 'aprobada';
        return jsonResponse(<String, Object?>{
          'data': <String, Object?>{'id': 1},
        });
      }
      if (metodo == 'POST' && ruta == '/notificaciones/puntos/2/rechazar') {
        estado2 = 'rechazada';
        return jsonResponse(<String, Object?>{
          'data': <String, Object?>{'id': 2},
        });
      }
      return jsonResponse(<String, Object?>{});
    }, size: const Size(1280, 900));

    await tester.tap(find.byTooltip('Notificaciones (2 pendientes)'));
    await tester.pumpAndSettle();
    expect(find.text('Propuestas de puntos (2)'), findsOneWidget);
    expect(find.text('Condominio Parque Norte'), findsOneWidget);

    await tester.tap(find.text('Aceptar').first);
    await tester.pumpAndSettle();
    expect(log.lines, contains('POST /notificaciones/puntos/1/aprobar'));

    await tester.tap(find.text('Rechazar').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motivo del rechazo'),
      'Pasaje demasiado estrecho para camión',
    );
    await tester.tap(find.text('Rechazar propuesta'));
    await tester.pumpAndSettle();
    expect(log.lines, contains('POST /notificaciones/puntos/2/rechazar'));
  });
}
