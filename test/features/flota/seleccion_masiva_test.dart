import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/accion_masiva.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _punto(int id, String nombre) => <String, Object?>{
  'id': id,
  'nombre': nombre,
  'direccion': 'Calle $id',
  'tipo_punto': 'calle',
  'latitud': -38.73 - id / 500,
  'longitud': -72.60,
  'porcentaje_llenado': 90,
  'estado_llenado': 'lleno',
  'activo': true,
};

void main() {
  test('el resumen cuenta lo que se aplica y lo que se omite', () {
    final r = ResultadoMasivo.fromJson(<String, dynamic>{
      'aplicados': List<int>.generate(12, (int i) => i),
      'omitidos': <Object?>[
        for (var i = 0; i < 3; i++)
          <String, dynamic>{'id': 100 + i, 'codigo': 'en_ruta'},
      ],
    });

    expect(resumenMasivo(AccionMasiva.desactivar, r), <String>[
      'Se desactivarán 12 puntos.',
      '3 se omiten porque están en ruta.',
    ]);
  });

  testWidgets('marcar en la lista, confirmar y ver el resultado', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'Mapa',
      (String metodo, String ruta) {
        if (metodo == 'GET' && ruta == '/puntos') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[_punto(1, 'Uno'), _punto(2, 'Dos')],
          });
        }
        if (metodo == 'POST' && ruta == '/puntos/masivo') {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'aplicados': <int>[1],
              'desactivados': <int>[],
              'omitidos': <Object?>[
                <String, Object?>{
                  'id': 2,
                  'nombre': 'Dos',
                  'activo': true,
                  'codigo': 'con_historial',
                  'motivo': 'Tiene historial: estuvo en rutas',
                },
              ],
            },
          });
        }
        return jsonResponse(<String, Object?>{});
      },
      prefs: <String, Object>{
        'mapa_lista': 'contenedores',
        'mapa_filtro_sector': 'todos',
      },
    );

    Future<void> tocar(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tocar(find.text('Seleccionar'));
    expect(find.text('0 seleccionados'), findsOneWidget);
    await tocar(find.text('Seleccionar todos los visibles'));
    expect(find.text('2 seleccionados'), findsOneWidget);
    await tocar(find.byType(Checkbox).first);
    expect(find.text('1 seleccionado'), findsOneWidget);
    await tocar(find.byType(Checkbox).first);

    await tocar(find.widgetWithText(FilledButton, 'Eliminar'));
    expect(find.textContaining('Se eliminará 1 punto.'), findsOneWidget);
    expect(log.bodies.last['simular'], isTrue);
    await tocar(find.text('Desactivar el que tiene historial'));
    await tocar(find.widgetWithText(FilledButton, 'Eliminar 1'));

    expect(find.text('Resultado'), findsOneWidget);
    expect(log.bodies.last['simular'], isFalse);
    expect(log.bodies.last['desactivar_con_historial'], isTrue);
    expect((log.bodies.last['punto_ids'] as List<dynamic>).toSet(), <int>{
      1,
      2,
    });
    await tocar(find.text('Cerrar'));
    expect(find.text('0 seleccionados'), findsOneWidget);
  });
}
