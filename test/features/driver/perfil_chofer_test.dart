import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_chofer_avatar.dart';
import 'package:logistica_camion_front_end/features/driver/presentation/perfil_chofer.dart';

import '../../support/admin_harness.dart';
import '../../support/pump_app.dart';
import '../../support/ruta_fixture.dart';

Future<void> _pumpChofer(
  WidgetTester tester, {
  String? nombre = 'Pedro Soto',
  Size size = const Size(1200, 900),
  http.Client? client,
}) {
  return pumpApp(
    tester,
    size: size,
    client:
        client ??
        MockClient((http.Request r) async => jsonResponse(rutaActivaJson())),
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

  testWidgets(
    'en escritorio la cabecera muestra avatar vectorial, nombre y rol',
    (tester) async {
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
        find.descendant(of: cabecera, matching: find.byType(EcoChoferAvatar)),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: cabecera, matching: find.text('Pedro Soto')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mi perfil'), findsOneWidget);
      expect(find.text('Personalizar mi avatar'), findsOneWidget);
      expect(find.text('pedro@ecoruta.test'), findsOneWidget);
      expect(find.text('KJTR-21'), findsOneWidget);
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Mi perfil'), findsNothing);
    },
  );

  testWidgets('en celular muestra el avatar y abre el perfil al tocarlo', (
    tester,
  ) async {
    await _pumpChofer(tester, size: const Size(360, 800));

    expect(find.byTooltip('Mi perfil: Pedro Soto'), findsOneWidget);
    // El nombre no se ve en la cabecera, solo el avatar.
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Pedro Soto'),
      ),
      findsNothing,
    );

    await tester.tap(find.byTooltip('Mi perfil: Pedro Soto'));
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
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(EcoChoferAvatar),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'chofer personaliza su avatar, guarda vía PUT /chofer/avatar y actualiza la vista en vivo',
    (tester) async {
      final log = <String>[];
      Map<String, dynamic>? bodyEnviado;

      final client = MockClient((http.Request r) async {
        final ruta = r.url.path.replaceFirst('/api/v1', '');
        log.add('${r.method} $ruta');
        if (ruta == '/chofer/avatar' && r.method == 'PUT') {
          bodyEnviado = jsonDecode(r.body) as Map<String, dynamic>;
          return jsonResponse(<String, Object?>{'data': bodyEnviado});
        }
        return jsonResponse(rutaActivaJson());
      });

      await _pumpChofer(tester, client: client);

      // Abre Mi perfil y luego Personalizar mi avatar.
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Pedro Soto'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Personalizar mi avatar'));
      await tester.pumpAndSettle();

      expect(find.text('Vista previa en vivo'), findsOneWidget);

      await tester.tap(find.text('Ondas'));
      await tester.tap(find.text('Pelirrojo'));
      await tester.tap(find.text('Moreno'));
      await tester.ensureVisible(find.text('Usar lentes'));
      await tester.tap(find.text('Usar lentes'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Guardar avatar'));
      await tester.pumpAndSettle();

      expect(log, contains('PUT /chofer/avatar'));
      expect(bodyEnviado, <String, Object?>{
        'peinado': 'ondas',
        'color_pelo': 'pelirrojo',
        'tono_piel': 'moreno',
        'lentes': true,
      });

      // El avatar en la cabecera se actualizó de inmediato.
      final avatarCabecera = tester.widget<EcoChoferAvatar>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(EcoChoferAvatar),
        ),
      );
      expect(avatarCabecera.config.peinado, 'ondas');
      expect(avatarCabecera.config.colorPelo, 'pelirrojo');
      expect(avatarCabecera.config.tonoPiel, 'moreno');
      expect(avatarCabecera.config.lentes, isTrue);
    },
  );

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
