import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/features/admin/presentation/admin_shell_screen.dart';
import 'package:logistica_camion_front_end/features/auth/presentation/login_screen.dart';
import 'package:logistica_camion_front_end/features/driver/presentation/driver_shell_screen.dart';

import '../../support/pump_app.dart';

Future<void> iniciarSesion(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'x@ecoruta.test');
  await tester.enterText(find.byType(TextFormField).at(1), 'password');
  await tester.tap(find.text('Ingresar'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin sesión muestra el login y valida los campos', (
    tester,
  ) async {
    await pumpApp(tester, client: clientReturning((_) => loginOk('chofer')));

    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    expect(find.text('Ingresa un correo válido'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña'), findsOneWidget);
  });

  testWidgets('el administrador entra al portal admin', (tester) async {
    await pumpApp(
      tester,
      client: clientReturning((_) => loginOk('administrador')),
    );

    await iniciarSesion(tester);

    expect(find.byType(AdminShellScreen), findsOneWidget);
  });

  testWidgets('el chofer entra a la vista de chofer', (tester) async {
    await pumpApp(tester, client: clientReturning((_) => loginOk('chofer')));

    await iniciarSesion(tester);

    expect(find.byType(DriverShellScreen), findsOneWidget);
  });

  testWidgets('un rol sin vista (sysadmin) no inicia sesión', (tester) async {
    await pumpApp(tester, client: clientReturning((_) => loginOk('sysadmin')));

    await iniciarSesion(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('no tiene una vista'), findsOneWidget);
  });

  testWidgets('credenciales inválidas muestran el error', (tester) async {
    await pumpApp(
      tester,
      client: clientReturning((_) => http.Response('{}', 401)),
    );

    await iniciarSesion(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets(
    'cuenta desactivada y demasiados intentos tienen mensaje propio',
    (tester) async {
      await pumpApp(
        tester,
        client: clientReturning((_) => http.Response('{}', 403)),
      );
      await iniciarSesion(tester);
      expect(find.text('La cuenta está desactivada.'), findsOneWidget);

      await pumpApp(
        tester,
        client: clientReturning((_) => http.Response('{}', 429)),
      );
      await iniciarSesion(tester);
      expect(find.textContaining('Demasiados intentos'), findsOneWidget);
    },
  );

  testWidgets('la sesión guardada se restaura al abrir la app', (tester) async {
    await pumpApp(
      tester,
      client: clientReturning((_) => http.Response('{}', 500)),
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      },
    );

    expect(find.byType(DriverShellScreen), findsOneWidget);
  });

  testWidgets('cerrar sesión vuelve al login y borra la sesión', (
    tester,
  ) async {
    var logoutLlamado = false;
    await pumpApp(
      tester,
      client: clientReturning((http.Request request) {
        if (request.url.path.endsWith('/auth/logout')) {
          logoutLlamado = true;
          expect(request.headers['Authorization'], 'Bearer 1|abc');
        }
        return loginOk('administrador');
      }),
    );
    await iniciarSesion(tester);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Seguro que quieres cerrar sesión?'), findsOneWidget);
    expect(logoutLlamado, isFalse);
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(logoutLlamado, isTrue);
  });
}
