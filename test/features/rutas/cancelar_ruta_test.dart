import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/admin_harness.dart';
import '../../support/ruta_fixture.dart';

const Size _alto = Size(1200, 2600);

void main() {
  testWidgets('el admin cancela una ruta con motivo y la lista se recarga', (
    tester,
  ) async {
    var cancelada = false;
    final log = await pumpAdminSection(tester, 'Rutas', (
      String metodo,
      String ruta,
    ) {
      if (metodo == 'POST' && ruta == '/rutas/7/cancelar') {
        cancelada = true;
        return jsonResponse(<String, Object?>{
          'data': (rutaActivaJson()['data']! as Map<String, Object?>)
            ..['estado'] = 'cancelada',
        });
      }
      if (ruta.startsWith('/rutas')) {
        final data = (rutaActivaJson()['data']! as Map<String, Object?>)
          ..['chofer'] = <String, Object?>{'id': 5, 'nombre': 'Pedro Soto'};
        if (cancelada) {
          data
            ..['estado'] = 'cancelada'
            ..['motivo_cancelacion'] = 'Camión con falla';
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[data],
        });
      }
      return jsonResponse(<String, Object?>{'data': <Object?>[]});
    }, size: _alto);

    await tester.ensureVisible(find.text('Cancelar ruta'));
    await tester.tap(find.text('Cancelar ruta'));
    await tester.pumpAndSettle();

    // Sin motivo no se confirma.
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar ruta'));
    await tester.pumpAndSettle();
    expect(find.text('Indica el motivo de la cancelación'), findsOneWidget);
    expect(log.lines, isNot(contains('POST /rutas/7/cancelar')));

    await tester.enterText(find.byType(TextFormField), 'Camión con falla');
    await tester.tap(find.widgetWithText(FilledButton, 'Cancelar ruta'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('POST /rutas/7/cancelar'));
    expect(log.bodies.last['motivo'], 'Camión con falla');
    expect(find.text('Motivo: Camión con falla'), findsOneWidget);
    // Cancelada: ya no se ofrece cancelar de nuevo.
    expect(find.widgetWithText(OutlinedButton, 'Cancelar ruta'), findsNothing);
  });

  testWidgets('una ruta completada no ofrece cancelar', (tester) async {
    await pumpAdminSection(tester, 'Rutas', (String metodo, String ruta) {
      if (ruta.startsWith('/rutas')) {
        return jsonResponse(<String, Object?>{
          'data': <Object?>[rutaActivaJson(estado: 'completada')['data']],
        });
      }
      return http.Response('{"data":[]}', 200);
    }, size: _alto);

    expect(find.textContaining('#7 · Completada'), findsOneWidget);
    expect(find.text('Cancelar ruta'), findsNothing);
  });
}
