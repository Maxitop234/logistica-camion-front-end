import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/security/generador_password.dart';
import 'package:logistica_camion_front_end/features/admin/presentation/admin_shell_screen.dart';
import 'package:logistica_camion_front_end/features/auth/presentation/cambiar_password_screen.dart';
import 'package:logistica_camion_front_end/features/auth/presentation/login_screen.dart';
import 'package:logistica_camion_front_end/features/auth/presentation/recuperacion_screens.dart';

import '../../support/pump_app.dart';

Future<void> iniciarSesion(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'x@ecoruta.test');
  await tester.enterText(find.byType(TextFormField).at(1), 'password');
  await tester.tap(find.text('Ingresar'));
  await tester.pumpAndSettle();
}

http.Response _sesion(String role, {Map<String, Object?> user = const {}}) =>
    http.Response(
      jsonEncode(<String, Object?>{
        'token': '1|abc',
        'token_type': 'Bearer',
        'role': role,
        'user': <String, Object?>{
          'id': 1,
          'email': '$role@ecoruta.test',
          'role': role,
          'perfil': <String, Object?>{'nombre': 'Usuario'},
          ...user,
        },
      }),
      200,
    );

void main() {
  test(
    'la contraseña generada es larga, aleatoria y sin símbolos ambiguos',
    () {
      final a = generarPasswordSegura();
      final b = generarPasswordSegura();
      expect(a.length, 16);
      expect(a, isNot(b));
      expect(
        RegExp(r'[0O1lI]').hasMatch(generarPasswordSegura(largo: 200)),
        isFalse,
      );
      expect(
        generarPasswordSegura(random: Random(1)),
        generarPasswordSegura(random: Random(1)),
      );
    },
  );

  test('valida el largo mínimo de la contraseña nueva', () {
    expect(validarPasswordNueva('corta'), 'Mínimo 10 caracteres');
    expect(validarPasswordNueva(null), isNotNull);
    expect(validarPasswordNueva('Zorro-Azul-4821'), isNull);
  });

  test('lee el enlace de recuperación del correo', () {
    final enlace = enlaceDeRecuperacion(
      Uri.parse('https://app.test/#/restablecer?token=abc&email=a%40b.cl'),
    );
    expect(enlace?.token, 'abc');
    expect(enlace?.email, 'a@b.cl');
    expect(enlaceDeRecuperacion(Uri.parse('https://app.test/')), isNull);
    expect(
      enlaceDeRecuperacion(Uri.parse('https://app.test/#/restablecer')),
      isNull,
    );
  });

  testWidgets('con cambio de contraseña pendiente se fuerza la pantalla', (
    tester,
  ) async {
    await pumpApp(
      tester,
      client: clientReturning(
        (_) => _sesion(
          'chofer',
          user: <String, Object?>{'debe_cambiar_password': true},
        ),
      ),
    );

    await iniciarSesion(tester);

    expect(find.byType(CambiarPasswordScreen), findsOneWidget);
    expect(find.text('Elige una contraseña nueva'), findsOneWidget);
  });

  testWidgets('el login pide el código de dos pasos tras la contraseña', (
    tester,
  ) async {
    final rutas = <String>[];
    await pumpApp(
      tester,
      client: clientReturning((http.Request r) {
        rutas.add(r.url.path);
        if (r.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode(<String, Object?>{
              'requiere_dos_pasos': true,
              'desafio': 'xyz',
              'vence_en_segundos': 300,
            }),
            200,
          );
        }
        if (r.url.path.endsWith('/auth/dos-pasos/desafio')) {
          final cuerpo = jsonDecode(r.body) as Map<String, dynamic>;
          return cuerpo['codigo'] == '123456'
              ? _sesion('administrador')
              : http.Response('{"message":"Código inválido."}', 401);
        }
        return http.Response('{"data":[]}', 200);
      }),
    );

    await iniciarSesion(tester);
    expect(find.text('Verificar'), findsOneWidget);
    expect(find.byType(AdminShellScreen), findsNothing);

    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('Verificar'));
    await tester.pumpAndSettle();
    expect(find.text('El código no es correcto.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verificar'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminShellScreen), findsOneWidget);
  });

  testWidgets(
    '«¿Olvidaste tu contraseña?» solo aparece si el servidor lo ofrece',
    (tester) async {
      await pumpApp(
        tester,
        client: clientReturning((http.Request r) {
          if (r.url.path.endsWith('/auth/opciones')) {
            return http.Response(
              '{"modo_demo":false,"recuperacion_por_correo":true}',
              200,
            );
          }
          return http.Response('{}', 404);
        }),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    },
  );

  testWidgets('sin la opción del servidor no hay enlace de recuperación', (
    tester,
  ) async {
    await pumpApp(
      tester,
      client: clientReturning((_) => http.Response('{}', 404)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsNothing);
  });

  testWidgets('un token vencido vuelve al login con un aviso claro', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'administrador',
        'auth_email': 'a@ecoruta.test',
      },
      client: clientReturning((_) => http.Response('{}', 401)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('Tu sesión venció'), findsOneWidget);
  });
}
