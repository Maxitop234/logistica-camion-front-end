import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/export/guardar_archivo.dart';
import 'package:logistica_camion_front_end/features/importaciones/data/importaciones_repository.dart';
import 'package:logistica_camion_front_end/features/importaciones/domain/analisis_importacion.dart';

import '../../support/admin_harness.dart';

void main() {
  test('el CSV de credenciales neutraliza fórmulas', () {
    final csv = csvCredenciales(const <Credencial>[
      Credencial('=1+1', 'a@b.cl', 'Clave2345abc'),
    ]);

    expect(csv, startsWith('﻿'));
    expect(csv, contains('"\'=1+1";"a@b.cl";"Clave2345abc"'));
  });

  testWidgets('muestra la vista previa, importa y entrega las credenciales', (
    tester,
  ) async {
    final guardados = <String>[];
    final log = await pumpAdminSection(
      tester,
      'Choferes',
      (metodo, ruta) {
        if (ruta.endsWith('/analizar')) {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'columnas': <String>['Nombre', 'RUT', 'Correo'],
              'campos': <Object?>[
                <String, Object?>{
                  'clave': 'nombre',
                  'etiqueta': 'Nombre',
                  'obligatorio': true,
                  'columna': 0,
                },
              ],
              'filas': <Object?>[
                <String, Object?>{
                  'linea': 2,
                  'estado': 'valida',
                  'datos': <String, Object?>{'nombre': 'Chofer Ejemplo'},
                  'mensajes': <String>[],
                },
              ],
              'resumen': <String, Object?>{
                'validas': 1,
                'sin_ubicacion': 0,
                'duplicadas': 0,
                'errores': 0,
              },
              'sectores_nuevos': <String>[],
            },
          });
        }
        if (ruta.endsWith('/confirmar')) {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'creados': 1,
              'sin_ubicacion': 0,
              'omitidos': 0,
              'credenciales': <Object?>[
                <String, Object?>{
                  'nombre': 'Chofer Ejemplo',
                  'email': 'ejemplo@ecoruta.test',
                  'password': 'Clave2345abc',
                },
              ],
            },
          });
        }
        return jsonResponse(<String, Object?>{'data': <Object?>[]});
      },
      overrides: [
        seleccionarPlanillaProvider.overrideWithValue(
          () async => ArchivoElegido('choferes.csv', Uint8List.fromList([1])),
        ),
        guardarArchivoProvider.overrideWithValue((nombre, bytes, tipo) async {
          guardados.add(nombre);
          return 'Guardado';
        }),
      ],
    );

    await tester.tap(find.text('Importar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir archivo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 válida(s)'), findsOneWidget);
    expect(log.lines.join(), isNot(contains('/confirmar')));

    await tester.tap(find.widgetWithText(FilledButton, 'Importar 1 fila(s)'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /importaciones/choferes/confirmar'));
    expect(guardados, <String>['credenciales_choferes.csv']);
  });
}
