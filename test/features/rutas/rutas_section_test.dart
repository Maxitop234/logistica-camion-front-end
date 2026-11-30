import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/format/zona_horaria.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/planta.dart';

import '../../support/admin_harness.dart';
import '../../support/ruta_fixture.dart';

const Size _alto = Size(1200, 2600);

Map<String, Object?> _camion(
  int id,
  String patente,
  String estado, {
  int? chofer,
}) => <String, Object?>{
  'id': id,
  'patente': patente,
  'marca': 'Hino',
  'modelo': '500',
  'anio': 2021,
  'capacidad_kg': '8000.00',
  'estado_operativo': estado,
  'chofer_actual': chofer == null
      ? null
      : <String, Object?>{'id': chofer, 'nombre': 'Pedro Soto'},
};

Map<String, Object?> _chofer(
  int id,
  String nombre, {
  bool activo = true,
  int? camion,
  String? patente,
}) => <String, Object?>{
  'id': id,
  'email': 'c$id@ecoruta.test',
  'is_active': activo,
  'nombre': nombre,
  'licencia_clase': 'A4',
  'disponible': true,
  'camion_actual': camion == null
      ? null
      : <String, Object?>{'id': camion, 'patente': patente},
};

/// Backend con camiones y choferes; [rutas] responde `/rutas*`.
http.Response Function(String, String) _backend(
  http.Response Function(String metodo, String ruta) rutas,
) {
  return (String metodo, String ruta) {
    if (ruta.startsWith('/camiones')) {
      return jsonResponse(<String, Object?>{
        'data': <Object?>[
          _camion(1, 'AA1111', 'disponible', chofer: 5),
          _camion(2, 'BB2222', 'disponible'),
          _camion(3, 'CC3333', 'en_ruta'),
        ],
      });
    }
    if (ruta.startsWith('/choferes')) {
      return jsonResponse(<String, Object?>{
        'data': <Object?>[
          _chofer(5, 'Pedro Soto', camion: 1, patente: 'AA1111'),
          _chofer(6, 'Camila Rojas'),
          _chofer(8, 'Chofer Inactivo', activo: false),
        ],
      });
    }
    if (ruta.startsWith('/rutas/multiples/disponibles')) {
      return jsonResponse(<String, Object?>{
        'data': <String, Object?>{
          'activos': 3,
          'alto': 2,
          'lleno': 1,
          'en_otra_ruta': 0,
          'puntos': <Object?>[
            for (final (int id, String nivel) in <(int, String)>[
              (1, 'alto'),
              (2, 'lleno'),
              (3, 'alto'),
            ])
              <String, Object?>{
                'id': id,
                'nombre': 'Punto $id',
                'latitud': -38.73,
                'longitud': -72.6,
                'estado_llenado': nivel,
                'porcentaje_llenado': 80,
              },
          ],
        },
      });
    }
    return rutas(metodo, ruta);
  };
}

/// El campo de selección (zona tocable) que muestra [texto].
Finder _campo(String texto) =>
    find.ancestor(of: find.text(texto), matching: find.byType(InkWell)).first;

Future<void> _elegir(WidgetTester tester, String campo, String opcion) async {
  await tester.ensureVisible(_campo(campo));
  await tester.tap(_campo(campo));
  await tester.pumpAndSettle();
  await tester.tap(find.text(opcion).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lista las rutas activas de cualquier fecha', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'Rutas',
      _backend(
        (_, _) => jsonResponse(<String, Object?>{
          'data': <Object?>[
            (rutaActivaJson(estado: 'en_curso')['data']!
                  as Map<String, Object?>)
              ..['chofer'] = <String, Object?>{'id': 5, 'nombre': 'Pedro Soto'},
          ],
        }),
      ),
      size: _alto,
    );

    expect(
      log.lines,
      contains(
        'GET /rutas?estado=en_curso%2Cpendiente_ubicacion%2Cplanificada',
      ),
    );
    expect(find.text('Ruta #7'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);

    await tester.ensureVisible(find.text('Ver detalle'));
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    expect(find.text('Ruta #7 · En curso'), findsOneWidget);
    expect(find.text('1. Condominio Los Pablos'), findsOneWidget);
  });

  testWidgets('filtra por estado', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'Rutas',
      _backend((_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]})),
      size: _alto,
    );
    await tester.ensureVisible(find.text('Completada'));
    await tester.tap(find.text('Completada'));
    await tester.pumpAndSettle();

    expect(log.lines.last, endsWith('?estado=completada&limite=11'));
    expect(find.text('No hay rutas.'), findsOneWidget);
  });

  testWidgets(
    'elegir un chofer con camión lo deja autoseleccionado y bloqueado',
    (tester) async {
      final log = await pumpAdminSection(
        tester,
        'Rutas',
        _backend((metodo, _) {
          if (metodo == 'POST') {
            return jsonResponse(rutaActivaJson(), 201);
          }
          return jsonResponse(<String, Object?>{'data': <Object?>[]});
        }),
        size: _alto,
      );

      // Nunca aparecen inactivos ni camiones fuera de servicio.
      await tester.tap(_campo('Selecciona un chofer'));
      await tester.pumpAndSettle();
      expect(find.text('Pedro Soto'), findsOneWidget);
      expect(find.text('Camila Rojas'), findsOneWidget);
      expect(find.text('Chofer Inactivo'), findsNothing);
      await tester.tap(find.text('Pedro Soto'));
      await tester.pumpAndSettle();

      // El camión del chofer queda fijo y no se puede abrir.
      expect(find.text('AA1111 · Hino 500'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      await tester.tap(find.text('AA1111 · Hino 500'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsNothing);

      await tester.tap(find.text('Generar ruta'));
      await tester.pumpAndSettle();

      expect(log.lines, contains('POST /rutas/generar'));
      final cuerpo = log.bodies.single;
      expect(cuerpo['camion_id'], 1);
      expect(cuerpo['chofer_id'], 5);
      expect(cuerpo['fecha_programada'], fechaApi(hoyNegocio()));
      // El origen lo decide el backend (último GPS válido o planta).
      expect(cuerpo.containsKey('origen'), isFalse);
      // Solo aviso de éxito: sin mapa ni paradas bajo el formulario.
      expect(
        find.textContaining('Ruta #7 generada con 3 paradas'),
        findsOneWidget,
      );
      expect(find.text('Paradas en orden'), findsNothing);
    },
  );

  testWidgets('un chofer sin camión solo ofrece camiones libres', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Rutas',
      _backend((_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]})),
      size: _alto,
    );
    await _elegir(tester, 'Selecciona un chofer', 'Camila Rojas');

    await tester.tap(_campo('Selecciona un camión'));
    await tester.pumpAndSettle();
    expect(find.text('BB2222 · Hino 500'), findsOneWidget);
    expect(find.textContaining('AA1111'), findsNothing);
    expect(find.textContaining('CC3333'), findsNothing);
  });

  testWidgets('por camión: cambiar la selección recalcula el chofer', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Rutas',
      _backend((_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]})),
      size: _alto,
    );
    await tester.tap(find.text('Elegir por camión'));
    await tester.pumpAndSettle();

    await _elegir(tester, 'Selecciona un camión', 'AA1111 · Hino 500');
    expect(find.text('Pedro Soto'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    // Un camión libre desbloquea el chofer y ofrece solo choferes sin camión.
    await _elegir(tester, 'AA1111 · Hino 500', 'BB2222 · Hino 500');
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    expect(find.text('Pedro Soto'), findsNothing);
    await tester.tap(_campo('Selecciona un chofer'));
    await tester.pumpAndSettle();
    expect(find.text('Camila Rojas'), findsOneWidget);
    expect(find.text('Pedro Soto'), findsNothing);
  });

  testWidgets('la cantidad de puntos sincroniza barra y campo y se envía', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'Rutas',
      _backend((metodo, _) {
        if (metodo == 'POST') {
          return jsonResponse(<String, Object?>{
            'message': 'Solo quedan 2 puntos disponibles para esa fecha.',
          }, 409);
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
      size: _alto,
    );
    expect(
      find.text('3 de 3 puntos disponibles (1 Lleno, 2 Alto)'),
      findsOneWidget,
    );
    expect(find.text('Entran 1 Lleno y 2 Alto.'), findsOneWidget);

    final campo = find.widgetWithText(TextField, 'Cantidad');
    await tester.enterText(campo, '1');
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).value, 1);
    expect(find.text('Entran 1 Lleno y 0 Alto.'), findsOneWidget);

    // Sobre el máximo se recorta; el cero no se acepta.
    await tester.enterText(campo, '8');
    await tester.pump();
    expect(tester.widget<TextField>(campo).controller!.text, '3');
    await tester.enterText(campo, '0');
    await tester.pump();
    expect(find.text('Mínimo 1'), findsOneWidget);
    expect(tester.widget<Slider>(find.byType(Slider)).value, 3);

    tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campo).controller!.text, '2');

    await _elegir(tester, 'Selecciona un chofer', 'Pedro Soto');
    await tester.tap(find.text('Generar ruta'));
    await tester.pumpAndSettle();

    expect(log.bodies.single['cantidad'], 2);
    // Tras el rechazo se conserva la cantidad elegida.
    expect(tester.widget<TextField>(campo).controller!.text, '2');

    // En un celular tampoco se desborda.
    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('muestra el rechazo del backend al generar', (tester) async {
    await pumpAdminSection(
      tester,
      'Rutas',
      _backend((metodo, _) {
        if (metodo == 'POST') {
          return jsonResponse(<String, Object?>{
            'message': 'No hay puntos en estado alto o lleno.',
          }, 422);
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      }),
      size: _alto,
    );
    await _elegir(tester, 'Selecciona un chofer', 'Pedro Soto');
    await tester.tap(find.text('Generar ruta'));
    await tester.pumpAndSettle();

    expect(find.text('No hay puntos en estado alto o lleno.'), findsOneWidget);
  });

  testWidgets('sin endpoint en el backend usa datos de ejemplo', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Rutas',
      _backend(
        (_, _) => jsonResponse(<String, Object?>{
          'message': 'The route api/v1/rutas could not be found.',
        }, 404),
      ),
      size: _alto,
    );

    // Se muestran las rutas de ejemplo, sin aviso.
    expect(find.textContaining('Datos de ejemplo'), findsNothing);
    expect(find.text('Ruta #101'), findsOneWidget);
    expect(find.text('Ruta #102'), findsOneWidget);

    await _elegir(tester, 'Selecciona un chofer', 'Pedro Soto');
    await tester.tap(find.text('Generar ruta'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ruta #103 generada'), findsOneWidget);
    // Y aparece en el listado.
    expect(find.text('Ruta #103'), findsOneWidget);
  });
}
