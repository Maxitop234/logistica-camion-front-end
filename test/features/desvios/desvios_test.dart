import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/features/desvios/domain/desvio.dart';
import 'package:logistica_camion_front_end/features/desvios/domain/seguimiento.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

/// Polilínea codificada (precisión 1e5) para armar respuestas de prueba.
String codificar(List<(double, double)> puntos) {
  final b = StringBuffer();
  var pLat = 0;
  var pLng = 0;
  void valor(int v) {
    var n = v < 0 ? ~(v << 1) : v << 1;
    while (n >= 0x20) {
      b.writeCharCode((0x20 | (n & 0x1f)) + 63);
      n >>= 5;
    }
    b.writeCharCode(n + 63);
  }

  for (final (double lat, double lng) in puntos) {
    final la = (lat * 1e5).round();
    final lo = (lng * 1e5).round();
    valor(la - pLat);
    valor(lo - pLng);
    pLat = la;
    pLng = lo;
  }
  return b.toString();
}

Map<String, Object?> _desvioJson({int id = 4, String? motivo}) =>
    <String, Object?>{
      'id': id,
      'ruta_id': 7,
      'inicio_en': '2026-11-22T14:05:00Z',
      'fin_en': '2026-11-22T14:08:00Z',
      'distancia_m': 320,
      'max_separacion_m': 170,
      'geometria_real': codificar(<(double, double)>[
        (-38.7400, -72.6000),
        (-38.7385, -72.5975),
        (-38.7400, -72.5940),
      ]),
      'geometria_planificada': codificar(<(double, double)>[
        (-38.7400, -72.6000),
        (-38.7400, -72.5940),
      ]),
      'motivo_codigo': motivo,
      'motivo_texto': null,
      'revisado_en': null,
    };

void main() {
  group('dominio', () {
    test('tramosNoSeguidos marca lo que la traza no recorrió', () {
      const planificada = <GeoPunto>[
        GeoPunto(-38.74, -72.60),
        GeoPunto(-38.74, -72.58),
      ];
      // La traza cubre solo la primera mitad (~860 m de ~1,7 km).
      const real = <GeoPunto>[
        GeoPunto(-38.74, -72.60),
        GeoPunto(-38.74, -72.59),
      ];
      final r = tramosNoSeguidos(planificada, real);
      expect(r, hasLength(1));
      expect(r.single.first.longitud, greaterThan(-72.5905));
      expect(r.single.last.longitud, closeTo(-72.58, 1e-6));

      // Sin traza, toda la ruta queda sin recorrer; si la cubre, nada.
      expect(tramosNoSeguidos(planificada, const <GeoPunto>[]), hasLength(1));
      expect(
        tramosNoSeguidos(planificada, const <GeoPunto>[
          GeoPunto(-38.74, -72.60),
          GeoPunto(-38.74, -72.58),
        ]),
        isEmpty,
      );
    });

    test('interpreta un desvío y el reporte', () {
      final d = DesvioRuta.fromJson(_desvioJson(motivo: 'calle_cerrada_obras'));
      expect(d.motivo, MotivoDesvio.calleCerrada);
      expect(d.real, hasLength(3));
      expect(d.planificada, hasLength(2));
      expect(d.revisado, isFalse);

      final c = CalleProblematica.fromJson(<String, Object?>{
        'clave_tramo': 'a|b',
        'cantidad': 3,
        'rutas_distintas': 3,
        'choferes_distintos': 2,
        'ultima_vez': '2026-11-22T14:05:00Z',
        'sin_motivo': 1,
        'motivos': <String, Object?>{'calle_otro_sentido': 2},
        'comentarios': <String>['Obras en la esquina'],
        'geometria_planificada': null,
        'geometria_real': null,
      });
      expect(c.motivos[MotivoDesvio.calleOtroSentido], 2);
      expect(c.planificada, isEmpty);
    });
  });

  testWidgets('el chofer responde o omite un desvío (todo opcional)', (
    tester,
  ) async {
    final log = RequestLog();
    var pendientes = <Map<String, Object?>>[_desvioJson()];
    await pumpApp(
      tester,
      client: MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.lines.add('${r.method} $ruta');
        if (r.body.isNotEmpty) {
          log.bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
        }
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(<String, Object?>{'data': null});
        }
        if (ruta == '/chofer/desvios') {
          return jsonResponse(<String, Object?>{'data': pendientes});
        }
        if (ruta.startsWith('/chofer/desvios/')) {
          pendientes = <Map<String, Object?>>[];
          return jsonResponse(<String, Object?>{'data': <String, Object?>{}});
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
      size: const Size(1200, 1600),
      prefs: const <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      },
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Desvíos'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Desvíos por revisar'), findsOneWidget);
    expect(find.textContaining('320 m fuera de la ruta'), findsOneWidget);
    // Nada obligatorio: enviar está desactivado hasta elegir algo; omitir no.
    final enviar = find.widgetWithText(FilledButton, 'Enviar motivo');
    expect(tester.widget<FilledButton>(enviar).onPressed, isNull);

    await tester.ensureVisible(find.text('Calle cerrada / en obras'));
    await tester.tap(find.text('Calle cerrada / en obras'));
    await tester.pump();
    await tester.ensureVisible(enviar);
    await tester.tap(enviar);
    await tester.pumpAndSettle();

    expect(log.lines, contains('PUT /chofer/desvios/4/motivo'));
    expect(log.bodies.last, <String, Object?>{
      'motivo_codigo': 'calle_cerrada_obras',
    });
    expect(
      find.textContaining('No tienes desvíos por revisar'),
      findsOneWidget,
    );
  });

  testWidgets('el chofer puede omitir sin escribir nada', (tester) async {
    final log = RequestLog();
    await pumpApp(
      tester,
      client: MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        if (r.body.isNotEmpty) {
          log.bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
        }
        if (ruta == '/chofer/desvios') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[_desvioJson()],
          });
        }
        if (ruta == '/chofer/ruta-activa') {
          return jsonResponse(<String, Object?>{'data': null});
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
      size: const Size(1200, 1600),
      prefs: const <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      },
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Desvíos'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Omitir'));
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    expect(log.bodies.single, <String, Object?>{'omitir': true});
  });

  testWidgets('el administrador ve calles problemáticas y el seguimiento', (
    tester,
  ) async {
    final log = await pumpAdminSection(tester, 'Rutas', (
      String metodo,
      String ruta,
    ) {
      if (ruta.startsWith('/desvios/calles-problematicas')) {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            <String, Object?>{
              'clave_tramo': 'a|b',
              'cantidad': 3,
              'rutas_distintas': 3,
              'choferes_distintos': 2,
              'ultima_vez': '2026-11-22T14:05:00Z',
              'sin_motivo': 1,
              'motivos': <String, Object?>{'calle_otro_sentido': 2},
              'comentarios': <String>['Obras en la esquina'],
              'geometria_planificada': null,
              'geometria_real': null,
            },
          ],
        });
      }
      if (ruta == '/rutas/7/traza') {
        return jsonResponse(<String, Object?>{
          'data': <String, Object?>{
            'ruta_id': 7,
            'encoded_polyline': codificar(<(double, double)>[
              (-38.74, -72.60),
              (-38.74, -72.58),
            ]),
            'puntos': <Object?>[
              <String, Object?>{'latitud': -38.74, 'longitud': -72.60},
              <String, Object?>{'latitud': -38.7385, 'longitud': -72.595},
              <String, Object?>{'latitud': -38.74, 'longitud': -72.59},
            ],
          },
        });
      }
      if (ruta == '/rutas/7/desvios') {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_desvioJson(motivo: 'atajo_mas_rapido')],
        });
      }
      if (ruta.startsWith('/rutas')) {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[
            (rutaActivaJson(estado: 'en_curso')['data']!
                  as Map<String, Object?>)
              ..['chofer'] = <String, Object?>{'id': 5, 'nombre': 'Pedro'},
          ],
        });
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    }, size: const Size(1200, 3000));

    expect(find.text('Calles problemáticas'), findsOneWidget);
    expect(
      find.textContaining('3 desvíos · 3 rutas · 2 choferes'),
      findsOneWidget,
    );
    expect(find.text('Calle en otro sentido: 2'), findsOneWidget);
    expect(find.text('“Obras en la esquina”'), findsOneWidget);

    await tester.ensureVisible(find.text('Ver detalle'));
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    expect(log.lines, contains('GET /rutas/7/traza'));
    expect(log.lines, contains('GET /rutas/7/desvios'));
    expect(find.textContaining('Línea azul: recorrido real'), findsOneWidget);
    expect(find.text('Desvíos detectados (1)'), findsOneWidget);
    expect(find.textContaining('Atajo más rápido'), findsOneWidget);
  });
}
