import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/sensores/application/dispositivos_notifiers.dart';
import 'package:logistica_camion_front_end/features/sensores/presentation/estado_sensor_chip.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _sensor({
  int id = 1,
  String codigo = 'ECO-0001',
  String estado = 'activo',
  String conexion = 'en_linea',
  Map<String, Object?>? punto,
  int? porcentaje = 64,
  double? distancia = 60.5,
  List<Object?>? lecturas,
  int invalidas = 0,
  bool sinLecturas = false,
}) => <String, Object?>{
  'id': id,
  'codigo_hardware': codigo,
  'estado': estado,
  'estado_conexion': conexion,
  'punto': estado == 'pendiente'
      ? null
      : punto ??
            <String, Object?>{
              'id': 9,
              'nombre': 'Feria Pinto',
              'direccion': 'Barros Arana 1150',
              'porcentaje_llenado': porcentaje,
              'estado_llenado': 'medio',
            },
  'tipo_sensor': 'jsn_sr04t',
  'conectividad': 'wifi',
  'firmware_version': '0.1.0',
  'altura_contenedor_cm': 120,
  'distancia_lleno_cm': 25,
  'zona_ciega_cm': 20,
  'intervalo_lectura_seg': 1800,
  'bateria_voltaje': 3.9,
  'bateria_porcentaje': 70,
  'rssi_dbm': -64,
  'ultima_distancia_cm': distancia,
  'minutos_sin_reportar': 12,
  'lecturas_invalidas_seguidas': invalidas,
  'token_por_retirar': false,
  'es_simulado': false,
  'sin_lecturas': sinLecturas,
  'lecturas': ?lecturas,
};

void main() {
  testWidgets('lista sensores con su estado y los pendientes por vincular', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Sensores',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[
          _sensor(),
          _sensor(id: 2, codigo: 'ECO-0002', conexion: 'sin_reportar'),
          _sensor(id: 3, codigo: 'ECO-0003', conexion: 'bateria_baja'),
          _sensor(
            id: 4,
            codigo: 'ECO-0004',
            estado: 'pendiente',
            conexion: 'pendiente',
          ),
        ],
      }),
    );

    expect(find.text('Sensores nuevos por vincular (1)'), findsOneWidget);
    expect(find.text('ECO-0004'), findsOneWidget);
    expect(find.text('Vincular'), findsOneWidget);
    expect(find.text('Sensores vinculados (3)'), findsOneWidget);
    expect(find.text('En línea'), findsOneWidget);
    expect(find.text('Sin reportar'), findsOneWidget);
    expect(find.text('Batería baja'), findsOneWidget);
    expect(find.byType(EstadoSensorChip), findsNWidgets(3));
    expect(find.text('Hace 12 min'), findsWidgets);
    // Fuera de la demo no hay botón del simulador.
    expect(find.text('Completar lecturas'), findsNothing);
  });

  testWidgets('un sensor sin lecturas propias muestra "Sin lecturas aún"', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Sensores',
      (_, _) => jsonResponse(<String, Object?>{
        'data': <Object?>[
          _sensor(
            conexion: 'esperando_lectura',
            sinLecturas: true,
            porcentaje: null,
            distancia: null,
          ),
        ],
      }),
    );

    expect(find.text('Esperando lectura'), findsOneWidget);
    expect(find.text('Sin lecturas aún'), findsOneWidget);
    expect(find.text('En línea'), findsNothing);
    expect(find.textContaining('22 %'), findsNothing);
  });

  testWidgets('en demo el simulador se completa desde el botón', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Sensores', (metodo, ruta) {
      if (ruta == '/dispositivos/simulador/completar') {
        return jsonResponse(<String, Object?>{
          'data': <String, Object?>{'sensores': 2, 'lecturas': 14},
        });
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_sensor()],
      });
    }, overrides: <Override>[modoDemoProvider.overrideWithValue(true)]);

    await tester.tap(find.text('Completar lecturas'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /dispositivos/simulador/completar'));
    expect(find.text('14 lecturas enviadas.'), findsOneWidget);
  });

  testWidgets('sin sensores muestra un estado vacío', (tester) async {
    await pumpAdminSection(
      tester,
      'Sensores',
      (_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
    );
    expect(find.textContaining('Aún no hay sensores'), findsOneWidget);
    expect(find.text('Vincular sensor'), findsOneWidget);
  });

  testWidgets('aprueba un sensor pendiente con el código de la etiqueta', (
    tester,
  ) async {
    var aprobado = false;
    final log = await pumpAdminSection(tester, 'Sensores', (metodo, ruta) {
      if (ruta == '/dispositivos/aprobar') {
        aprobado = true;
        return jsonResponse(<String, Object?>{
          'data': _sensor(id: 4, codigo: 'ECO-0004'),
        }, 201);
      }
      if (ruta == '/puntos') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              'id': 9,
              'nombre': 'Feria Pinto',
              'direccion': 'Barros Arana 1150',
              'tipo_punto': 'calle',
              'latitud': -38.74,
              'longitud': -72.57,
              'activo': true,
              'tiene_sensor': false,
              'estado_llenado': null,
            },
          ],
        });
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[
          if (!aprobado)
            _sensor(
              id: 4,
              codigo: 'ECO-0004',
              estado: 'pendiente',
              conexion: 'pendiente',
            ),
        ],
      });
    });

    await tester.tap(find.text('Vincular'));
    await tester.pumpAndSettle();
    expect(find.text('Vincular sensor'), findsWidgets);

    // El lector de QR escribe "hardware|código": se reparte en los dos campos.
    await tester.enterText(
      find.widgetWithText(TextField, 'Escanear o pegar el QR'),
      'ECO-0004|K7QM-2XPD-9F4T',
    );
    await tester.pump();

    // Sin elegir punto no se envía.
    await tester.tap(find.text('Aprobar y vincular'));
    await tester.pumpAndSettle();
    expect(
      find.text('Elige el punto donde se instalará el sensor.'),
      findsOneWidget,
    );
    expect(log.lines.where((String l) => l.contains('aprobar')), isEmpty);

    await tester.tap(find.text('Elige un punto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feria Pinto').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aprobar y vincular'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /dispositivos/aprobar'));
    expect(log.bodies.last, <String, Object?>{
      'codigo_hardware': 'ECO-0004',
      'codigo_vinculacion': 'K7QM-2XPD-9F4T',
      'punto_id': 9,
    });
    expect(find.textContaining('vinculado a'), findsOneWidget);
    expect(find.text('Sensores nuevos por vincular (1)'), findsNothing);
  });

  testWidgets(
    'muestra el error del servidor al aprobar con un código incorrecto',
    (tester) async {
      await pumpAdminSection(tester, 'Sensores', (metodo, ruta) {
        if (ruta == '/dispositivos/aprobar') {
          return jsonResponse(<String, Object?>{
            'message': 'Código de vinculación inválido.',
          }, 403);
        }
        if (ruta == '/puntos') {
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            _sensor(
              id: 4,
              codigo: 'ECO-0004',
              estado: 'pendiente',
              conexion: 'pendiente',
            ),
          ],
        });
      });

      await tester.tap(find.text('Vincular'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear punto'));
      await tester.pumpAndSettle();
      final campos = find.byType(TextFormField);
      await tester.enterText(campos.at(1), 'ZZZZ-ZZZZ-ZZZZ');
      await tester.enterText(campos.at(2), 'Condominio Nuevo');
      await tester.enterText(campos.at(3), 'Av. Alemania 100');
      await tester.enterText(campos.at(4), '-38.73');
      await tester.enterText(campos.at(5), '-72.60');
      await tester.tap(find.text('Aprobar y vincular'));
      await tester.pumpAndSettle();

      expect(find.text('Código de vinculación inválido.'), findsOneWidget);
    },
  );

  testWidgets(
    'detalle: lectura en vivo, historial y calibrar vacío con confirmación',
    (tester) async {
      var calibrado = false;
      var lecturasPedidas = 0;
      final log = await pumpAdminSection(
        tester,
        'Sensores',
        (metodo, ruta) {
          if (ruta == '/dispositivos/1/calibrar-vacio') {
            calibrado = true;
            return jsonResponse(<String, Object?>{
              'data': _sensor(
                porcentaje: 0,
                distancia: 60.5,
                lecturas: <Object?>[],
              ),
            });
          }
          if (ruta == '/dispositivos/1') {
            lecturasPedidas++;
            return jsonResponse(<String, Object?>{
              'data': _sensor(
                porcentaje: calibrado ? 0 : 50 + lecturasPedidas,
                invalidas: 3,
                lecturas: <Object?>[
                  <String, Object?>{
                    'valida': false,
                    'medido_en': '2026-11-23T14:00:00Z',
                    'distancia_cm': 7,
                    'motivo': 'zona_ciega',
                  },
                  <String, Object?>{
                    'valida': true,
                    'medido_en': '2026-11-23T13:30:00Z',
                    'distancia_cm': 60.5,
                    'porcentaje_llenado': 62,
                  },
                ],
              ),
            });
          }
          return jsonResponse(<String, Object?>{
            'data': <Object?>[_sensor()],
          });
        },
        overrides: [
          intervaloLecturaEnVivoProvider.overrideWithValue(
            const Duration(seconds: 2),
          ),
        ],
      );

      await tester.tap(find.text('ECO-0001'));
      await tester.pumpAndSettle();

      expect(find.text('Lectura en vivo'), findsOneWidget);
      expect(find.text('51 %'), findsOneWidget);
      expect(find.text('Descartada: Zona ciega (7.0 cm)'), findsOneWidget);
      expect(
        find.textContaining('3 lecturas inválidas seguidas'),
        findsOneWidget,
      );
      expect(find.textContaining('Batería: 3.90 V'), findsOneWidget);
      expect(find.textContaining('Señal: Regular'), findsOneWidget);

      // Refresco automático de la lectura en vivo.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('52 %'), findsOneWidget);

      // Calibrar vacío pide confirmación.
      await tester.tap(find.text('Calibrar vacío'));
      await tester.pumpAndSettle();
      expect(find.textContaining('contenedor vacío (0 %)'), findsOneWidget);
      expect(log.lines.where((String l) => l.contains('calibrar')), isEmpty);
      await tester.tap(find.text('Calibrar'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /dispositivos/1/calibrar-vacio'));
      expect(find.text('0 %'), findsOneWidget);
    },
  );

  testWidgets('rotar el token y desactivar piden confirmación y se ejecutan', (
    tester,
  ) async {
    var estado = 'activo';
    final log = await pumpAdminSection(tester, 'Sensores', (metodo, ruta) {
      if (ruta == '/dispositivos/1/desactivar') {
        estado = 'desactivado';
      }
      if (ruta.startsWith('/dispositivos/1')) {
        return jsonResponse(<String, Object?>{
          'data': _sensor(
            estado: estado,
            conexion: estado == 'activo' ? 'en_linea' : 'desactivado',
            lecturas: <Object?>[],
          ),
        });
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_sensor()],
      });
    });

    await tester.tap(find.text('ECO-0001'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rotar token'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('dejará de funcionar de inmediato'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(log.lines.where((String l) => l.contains('rotar')), isEmpty);

    await tester.tap(find.text('Rotar token'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Rotar token'));
    await tester.pumpAndSettle();
    expect(log.lines, contains('POST /dispositivos/1/rotar-token'));
    // El token nunca se muestra: el sensor lo retira solo.
    expect(find.textContaining('eco_iot_'), findsNothing);

    await tester.tap(find.text('Desactivar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();
    expect(log.lines, contains('POST /dispositivos/1/desactivar'));
    expect(find.text('Reactivar'), findsOneWidget);
  });

  testWidgets('mover: busca el punto destino por nombre o dirección', (
    tester,
  ) async {
    Map<String, Object?> punto(
      int id,
      String nombre,
      String direccion, {
      bool tieneSensor = false,
    }) => <String, Object?>{
      'id': id,
      'nombre': nombre,
      'direccion': direccion,
      'tipo_punto': 'calle',
      'latitud': -38.74,
      'longitud': -72.57,
      'activo': true,
      'tiene_sensor': tieneSensor,
      'estado_llenado': null,
    };

    final log = await pumpAdminSection(tester, 'Sensores', (metodo, ruta) {
      if (ruta == '/puntos') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            punto(9, 'Feria Pinto', 'Barros Arana 1150', tieneSensor: true),
            punto(10, 'Plaza Aníbal Pinto', 'Arturo Prat 600'),
            punto(11, 'Condominio Núñez', 'Av. Alemania 0450'),
            punto(12, 'Mall Mirador', 'Av. Alemania 0671'),
          ],
        });
      }
      if (ruta.startsWith('/dispositivos/1')) {
        return jsonResponse(<String, Object?>{
          'data': _sensor(lecturas: <Object?>[]),
        });
      }
      return jsonResponse(<String, Object?>{
        'data': <Object?>[_sensor()],
      });
    });

    await tester.tap(find.text('ECO-0001'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Mover'));
    await tester.pumpAndSettle();

    // Solo los puntos libres: el punto con sensor no aparece.
    expect(find.text('3 de 3 puntos'), findsOneWidget);
    expect(find.text('Plaza Aníbal Pinto'), findsOneWidget);
    expect(find.text('Condominio Núñez'), findsOneWidget);
    expect(find.text('Mall Mirador'), findsOneWidget);

    final buscador = find.widgetWithText(
      TextField,
      'Buscar por nombre o dirección',
    );

    // Busca también en la dirección.
    await tester.enterText(buscador, 'alemania');
    await tester.pump();
    expect(find.text('2 de 3 puntos'), findsOneWidget);
    expect(find.text('Plaza Aníbal Pinto'), findsNothing);

    // Sin importar mayúsculas ni tildes, y con varias palabras.
    await tester.enterText(buscador, 'NUNEZ alemania');
    await tester.pump();
    expect(find.text('1 de 3 puntos'), findsOneWidget);
    expect(find.text('Condominio Núñez'), findsOneWidget);
    expect(find.text('Mall Mirador'), findsNothing);

    await tester.enterText(buscador, 'xyz');
    await tester.pump();
    expect(find.text('Ningún punto coincide.'), findsOneWidget);

    // Limpiar vuelve a mostrar todos.
    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pump();
    expect(find.text('3 de 3 puntos'), findsOneWidget);

    await tester.enterText(buscador, 'mirador');
    await tester.pump();
    await tester.tap(find.text('Mall Mirador'));
    await tester.pumpAndSettle();
    expect(find.textContaining('a «Mall Mirador»'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mover'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /dispositivos/1/mover'));
    expect(log.bodies.last, <String, Object?>{'punto_id': 12});
  });
}
