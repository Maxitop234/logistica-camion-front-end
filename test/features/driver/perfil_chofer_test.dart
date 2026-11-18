import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/features/driver/presentation/perfil_chofer.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

Future<void> _pumpChofer(
  WidgetTester tester, {
  String? nombre = 'Pedro Soto',
  Size size = const Size(1200, 900),
}) {
  return pumpApp(
    tester,
    size: size,
    client: MockClient(
      (http.Request r) async => jsonResponse(rutaActivaJson()),
    ),
    prefs: <String, Object>{
      'auth_token': '1|abc',
      'auth_role': 'chofer',
      'auth_email': 'pedro@ecoruta.test',
      'auth_nombre': ?nombre,
    },
  );
}

void main() {
  test('iniciales del nombre', () {
    expect(iniciales('Pedro Ejemplo Soto'), 'PE');
    expect(iniciales('  ana  '), 'A');
    expect(iniciales('ñandú pérez'), 'ÑP');
    expect(iniciales(''), '?');
  });

  testWidgets('en escritorio la cabecera muestra nombre y rol', (tester) async {
    await _pumpChofer(tester);

    final cabecera = find.byType(AppBar);
    expect(
      find.descendant(of: cabecera, matching: find.text('Pedro Soto')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cabecera, matching: find.text('Chofer')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cabecera, matching: find.text('PS')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: cabecera, matching: find.text('Pedro Soto')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('pedro@ecoruta.test'), findsOneWidget);
    expect(find.text('KJTR-21'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('Mi perfil'), findsNothing);
  });

  testWidgets('en celular muestra las iniciales y el perfil al tocarlas', (
    tester,
  ) async {
    await _pumpChofer(tester, size: const Size(360, 800));

    expect(find.byTooltip('Mi perfil: Pedro Soto'), findsOneWidget);
    // El nombre no se ve en la cabecera, solo las iniciales.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Pedro Soto'),
      ),
      findsNothing,
    );

    await tester.tap(find.text('PS'));
    await tester.pumpAndSettle();
    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Pedro Soto'), findsOneWidget);
  });

  testWidgets('sin nombre guardado usa el correo', (tester) async {
    await _pumpChofer(tester, nombre: null);

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('pedro@ecoruta.test'),
      ),
      findsOneWidget,
    );
    expect(find.text('P'), findsOneWidget);
  });

  testWidgets('el portal de administrador no muestra perfil de chofer', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Camiones',
      (_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
    );
    expect(find.byType(PerfilChoferHeader), findsNothing);
  });
}
