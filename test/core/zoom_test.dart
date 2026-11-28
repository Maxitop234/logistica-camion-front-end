import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/pump_app.dart';
import '../support/visual_harness.dart';

import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

const Size _hd = Size(1280, 720);
const Size _fullHd = Size(1920, 1080);

http.Response _vacio(String m, String r) => http.Response('{"data": []}', 200);

Future<void> _abrir(
  WidgetTester tester,
  Size size, {
  String role = 'administrador',
}) => pumpApp(
  tester,
  size: size,
  client: MockClient((http.Request r) async => _vacio(r.method, r.url.path)),
  prefs: <String, Object>{
    'auth_token': '1|abc',
    'auth_role': role,
    'auth_email': '$role@ecoruta.test',
  },
);

void main() {
  group('sin controles de zoom', () {
    for (final rol in <String>['administrador', 'chofer']) {
      testWidgets('el $rol no ve botones de zoom', (tester) async {
        await _abrir(tester, _hd, role: rol);
        expect(find.byTooltip('Agrandar vista'), findsNothing);
        expect(find.byTooltip('Agrandar menú'), findsNothing);
        expect(find.text('100%'), findsNothing);
      });
    }
  });

  testWidgets('los diálogos incluyen la escala base de pantallas anchas', (
    tester,
  ) async {
    await _abrir(tester, _hd);
    await goToSection(tester, 'Camiones');
    await tester.tap(find.text('Nuevo camión'));
    await tester.pumpAndSettle();
    // Se mide la tarjeta del diálogo (el AlertDialog ocupa toda la pantalla).
    final dialogo = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(Material),
        )
        .first;
    final ancho =
        tester.getBottomRight(dialogo).dx - tester.getTopLeft(dialogo).dx;
    // Ancho lógico del diálogo = 480 (contenido) + 2 x 24 (relleno).
    expect(ancho, closeTo(528 * 1.15, 1));
  });

  group('en pantallas anchas no hay desborde ni texto cortado', () {
    for (final size in <Size>[_hd, _fullHd]) {
      for (final rol in <(String, List<String>)>[
        (
          'administrador',
          <String>['Mapa', 'Rutas', 'Analítica', 'Camiones', 'Choferes'],
        ),
        ('chofer', <String>['Mi ruta', 'Recolección']),
      ]) {
        testWidgets(
          '${rol.$1} a ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            await _abrir(tester, size, role: rol.$1);
            for (final seccion in rol.$2) {
              await goToSection(tester, seccion);
              expectNoClippedText(tester);
            }
          },
        );
      }
    }
  });
}
