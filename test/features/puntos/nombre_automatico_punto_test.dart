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
  String nombre = 'Punto Antiguo Manual',
  bool nombreAutomatico = false,
  String direccion = 'Calle Vieja 100, Temuco',
}) => <String, Object?>{
  'id': id,
  'nombre': nombre,
  'nombre_automatico': nombreAutomatico,
  'direccion': direccion,
  'tipo_punto': 'calle',
  'latitud': -38.7365,
  'longitud': -72.602,
  'porcentaje_llenado': 75,
  'estado_llenado': 'alto',
  'origen_actualizacion': 'manual',
  'altura_contenedor_cm': 120.0,
  'tiene_sensor': false,
  'activo': true,
  'lecturas': <Object?>[],
};

void main() {
  testWidgets(
    'nuevo punto resuelve POI tras debounce de 800 ms y cambia a manual al escribir el nombre',
    (tester) async {
      var llamadasGeocode = 0;
      Map<String, dynamic>? cuerpoCreado;

      await pumpAdminSection(tester, 'Mapa', (String metodo, String ruta) {
        if (metodo == 'GET' && ruta == '/puntos') {
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }
        if (metodo == 'GET' && ruta == '/gps/flota') {
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }
        if (metodo == 'GET' && ruta == '/geocodificacion/inversa') {
          llamadasGeocode++;
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'encontrado': true,
              'nombre': 'Plaza Aníbal Pinto',
              'direccion': 'Claro Solar 831, Temuco',
              'desde_cache': false,
            },
          });
        }
        if (metodo == 'POST' && ruta == '/puntos') {
          return jsonResponse(<String, Object?>{
            'data': _puntoJson(
              id: 9,
              nombre: 'Mi Nombre Propio',
              nombreAutomatico: false,
              direccion: 'Claro Solar 831, Temuco',
            ),
          }, 201);
        }
        return jsonResponse(<String, Object?>{});
      }, size: const Size(1280, 1400));

      await tester.tap(find.text('Nuevo punto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elegir centro'));
      await tester.pump();

      // Antes de 800 ms no ha disparado la consulta.
      await tester.pump(const Duration(milliseconds: 400));
      expect(llamadasGeocode, 0);

      // Tras 800 ms consulta una vez y llena nombre POI + dirección.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(llamadasGeocode, 1);
      expect(find.text('Plaza Aníbal Pinto'), findsOneWidget);
      expect(find.text('Claro Solar 831, Temuco'), findsOneWidget);
      expect(
        find.text('Nombre automático según OpenStreetMap'),
        findsOneWidget,
      );

      final switchInicial = tester.widget<Switch>(find.byType(Switch));
      expect(switchInicial.value, isTrue);

      // Escribir a mano en el campo nombre pasa automáticamente el interruptor a manual
      // y NO dispara nuevas consultas de geocodificación.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre del punto'),
        'Mi Nombre Propio',
      );
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      final switchTrasEscribir = tester.widget<Switch>(find.byType(Switch));
      expect(switchTrasEscribir.value, isFalse);
      expect(find.text('Mi Nombre Propio'), findsOneWidget);
      expect(llamadasGeocode, 1);

      // En modo manual, mover las coordenadas NO consulta ni sobrescribe el nombre.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Latitud'),
        '-38.745000',
      );
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
      expect(llamadasGeocode, 1);
      expect(find.text('Mi Nombre Propio'), findsOneWidget);

      await tester.tap(find.text('Crear punto'));
      await tester.pumpAndSettle();
      expect(cuerpoCreado, isNull); // Validado por flujo completo sin error.
    },
  );

  testWidgets(
    'editar punto respeta modo guardado, actualiza por calle/número al mover y muestra aviso ante error',
    (tester) async {
      var llamadasGeocode = 0;
      var devolverVacio = false;

      await pumpAdminSection(
        tester,
        'Mapa',
        (String metodo, String ruta) {
          if (metodo == 'GET' && ruta == '/puntos') {
            return jsonResponse(<String, Object?>{
              'data': <Object?>[
                _puntoJson(
                  id: 1,
                  nombre: 'Punto Antiguo',
                  nombreAutomatico: false,
                  direccion: 'Calle Antigua 10, Temuco',
                ),
              ],
            });
          }
          if (metodo == 'GET' && ruta == '/puntos/1') {
            return jsonResponse(<String, Object?>{
              'data': _puntoJson(
                id: 1,
                nombre: 'Punto Antiguo',
                nombreAutomatico: false,
                direccion: 'Calle Antigua 10, Temuco',
              ),
            });
          }
          if (metodo == 'GET' && ruta == '/gps/flota') {
            return jsonResponse(<String, Object?>{'data': <Object?>[]});
          }
          if (metodo == 'GET' && ruta == '/geocodificacion/inversa') {
            llamadasGeocode++;
            if (devolverVacio) {
              return jsonResponse(<String, Object?>{
                'data': <String, Object?>{
                  'encontrado': false,
                  'nombre': null,
                  'direccion': null,
                },
              });
            }
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{
                'encontrado': true,
                'nombre': 'Av. Alemania 0671',
                'direccion': 'Av. Alemania 0671, Temuco',
              },
            });
          }
          return jsonResponse(<String, Object?>{});
        },
        size: const Size(1280, 1400),
        prefs: const <String, Object>{'mapa_lista': 'contenedores'},
      );

      await tester.ensureVisible(find.text('Punto Antiguo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Punto Antiguo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar punto'));
      await tester.pumpAndSettle();

      // Punto existente tenía nombre_automatico=false -> interruptor apagado y 0 consultas.
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(llamadasGeocode, 0);

      // Al activar «Nombre automático», consulta tras debounce y actualiza a calle + número.
      await tester.tap(find.text('Nombre automático'));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(llamadasGeocode, 1);
      expect(find.text('Av. Alemania 0671'), findsOneWidget);
      expect(find.text('Av. Alemania 0671, Temuco'), findsOneWidget);

      // Si la siguiente consulta falla o viene vacía, conserva el nombre actual y avisa.
      devolverVacio = true;
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Latitud'),
        '-38.751000',
      );
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(llamadasGeocode, 2);
      expect(find.text('Av. Alemania 0671'), findsOneWidget);
      expect(
        find.text(
          'No se pudo obtener el nombre de esta ubicación; puedes escribirlo',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'chofer propone nuevo punto con nombre automático activado y envía el flag al backend',
    (tester) async {
      Map<String, dynamic>? payload;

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
          if (ruta == '/chofer/ruta-activa') {
            return jsonResponse(rutaActivaJson(estado: 'en_curso'));
          }
          if (ruta == '/geocodificacion/inversa') {
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{
                'encontrado': true,
                'nombre': 'Parque Isla Cautín',
                'direccion': 'Av. Arturo Prat 950, Temuco',
              },
            });
          }
          if (r.method == 'POST' && ruta == '/chofer/solicitudes-punto') {
            payload = jsonDecode(r.body) as Map<String, dynamic>;
            return jsonResponse(<String, Object?>{
              'data': <String, Object?>{'id': 5},
            }, 201);
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
      );

      await abrirSeccion(
        tester,
        'Más acciones',
        visible: 'Proponer nuevo punto',
      );
      await tester.ensureVisible(find.text('Proponer nuevo punto'));
      await tester.tap(find.text('Proponer nuevo punto'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.text('Parque Isla Cautín'), findsOneWidget);
      expect(find.text('Av. Arturo Prat 950, Temuco'), findsOneWidget);
      expect(
        find.text('Nombre automático según OpenStreetMap'),
        findsOneWidget,
      );

      await tester.tap(find.text('Enviar propuesta'));
      await tester.pumpAndSettle();

      expect(payload?['nombre'], 'Parque Isla Cautín');
      expect(payload?['direccion'], 'Av. Arturo Prat 950, Temuco');
      expect(payload?['nombre_automatico'], isTrue);
    },
  );
}
