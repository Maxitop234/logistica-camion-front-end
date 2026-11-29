import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/features/rutas/presentation/planificador_rutas_screen.dart';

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
    return rutas(metodo, ruta);
  };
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

  testWidgets('los dos botones abren el mismo planificador', (tester) async {
    await pumpAdminSection(
      tester,
      'Rutas',
      _backend(
        (_, ruta) => jsonResponse(<String, Object?>{
          'data': ruta == '/rutas/multiples/disponibles'
              ? <String, Object?>{
                  'activos': 0,
                  'alto': 0,
                  'lleno': 0,
                  'en_otra_ruta': 0,
                  'puntos': <Object?>[],
                }
              : <Object?>[],
        }),
      ),
      size: _alto,
    );
    for (final boton in <String>[
      'Generar ruta',
      'Generar rutas para varios choferes',
    ]) {
      await tester.ensureVisible(find.text(boton));
      await tester.tap(find.text(boton));
      await tester.pumpAndSettle();
      expect(find.byType(PlanificadorRutasScreen), findsOneWidget);
      // Un chofer sin camión toma uno libre; el inactivo no se puede marcar.
      expect(find.text('Camión BB2222'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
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
  });
}
