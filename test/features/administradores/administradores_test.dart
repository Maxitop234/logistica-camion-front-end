import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/settings/presentation/settings_screen.dart';

import '../../support/admin_harness.dart';

Map<String, Object?> _admin(
  int id, {
  bool activo = true,
  bool dosPasos = false,
}) => <String, Object?>{
  'id': id,
  'user_id': id + 10,
  'nombre': 'Admin $id',
  'cargo': null,
  'email': 'admin$id@ecoruta.test',
  'is_active': activo,
  'debe_cambiar_password': false,
  'dos_pasos_activo': dosPasos,
};

void main() {
  testWidgets(
    'restablecer a otro administrador pide mi contraseña y muestra la temporal una vez',
    (tester) async {
      final log = await pumpAdminSection(tester, 'Admins', (metodo, ruta) {
        if (metodo == 'POST') {
          return jsonResponse(<String, Object?>{
            'password': 'Temporal1234abcd',
          });
        }
        return jsonResponse(<String, Object?>{
          'data': <Object?>[_admin(1), _admin(2, dosPasos: true)],
        });
      }, prefs: <String, Object>{'auth_user_id': 11});

      expect(find.text('Admin 1 (tú)'), findsOneWidget);
      expect(find.text('Restablecer contraseña'), findsNWidgets(1));
      expect(find.text('Quitar 2FA'), findsOneWidget);

      await tester.tap(find.text('Restablecer contraseña'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'mi-clave-actual');
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();

      expect(log.bodies.first, <String, Object?>{
        'password_actual': 'mi-clave-actual',
      });
      expect(find.text('Temporal1234abcd'), findsOneWidget);
    },
  );

  testWidgets(
    'en Configuración la cuenta demo protegida ve seguridad bloqueada',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Mapa',
        (_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
        prefs: <String, Object>{'auth_cuenta_protegida': true},
      );
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Seguridad'), 200);

      expect(find.text('No disponible en la demostración.'), findsOneWidget);
      expect(find.text('Verificación en dos pasos'), findsOneWidget);
    },
  );

  testWidgets(
    'un administrador ve la verificación en dos pasos y cambiar contraseña',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Mapa',
        (_, _) => jsonResponse(<String, Object?>{'data': <Object?>[]}),
      );
      await tester.tap(find.byType(SettingsButton));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Seguridad'), 200);

      expect(find.text('Cambiar contraseña'), findsOneWidget);
      expect(find.text('Inactiva'), findsOneWidget);
      await tester.tap(find.text('Cambiar contraseña'));
      await tester.pumpAndSettle();
      expect(find.text('Contraseña actual'), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
    },
  );
}
