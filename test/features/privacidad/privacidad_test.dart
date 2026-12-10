import 'dart:convert';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/features/auth/data/auth_repository.dart';
import 'package:logistica_camion_front_end/features/driver/presentation/driver_shell_screen.dart';
import 'package:logistica_camion_front_end/features/privacidad/domain/aviso_privacidad.dart';
import 'package:logistica_camion_front_end/features/privacidad/presentation/aviso_privacidad_screen.dart';

import '../../support/pump_app.dart';
import '../auth/login_flow_test.dart' show iniciarSesion;

const Map<String, Object?> _aviso = <String, Object?>{
  'data': <String, Object?>{
    'version': '2026-12-10',
    'titulo': 'Aviso de privacidad de EcoRuta',
    'responsable': 'Somos Terranova',
    'contacto': null,
    'secciones': <Map<String, String>>[
      <String, String>{
        'titulo': 'Qué datos se recolectan',
        'texto': 'Nombre, teléfono y ubicación durante la ruta.',
      },
    ],
  },
};

http.Response _loginConAvisoPendiente() => http.Response(
  jsonEncode(<String, Object?>{
    'token': '1|abc',
    'token_type': 'Bearer',
    'role': 'chofer',
    'user': <String, Object?>{
      'id': 1,
      'email': 'chofer@ecoruta.test',
      'role': 'chofer',
      'is_active': true,
      'aviso_privacidad': <String, Object?>{
        'version_vigente': '2026-12-10',
        'pendiente': true,
      },
      'perfil': <String, Object?>{'nombre': 'Juana'},
    },
  }),
  200,
);

void main() {
  test('AvisoPrivacidad.fromJson lee versión y secciones', () {
    final aviso = AvisoPrivacidad.fromJson(_aviso);

    expect(aviso.version, '2026-12-10');
    expect(aviso.responsable, 'Somos Terranova');
    expect(aviso.contacto, isNull);
    expect(aviso.secciones.single.titulo, 'Qué datos se recolectan');
  });

  test('aviso pendiente solo si el backend lo indica', () {
    expect(
      AuthRepository.avisoPrivacidadPendiente(<String, dynamic>{
        'aviso_privacidad': <String, dynamic>{'pendiente': true},
      }),
      isTrue,
    );
    expect(
      AuthRepository.avisoPrivacidadPendiente(<String, dynamic>{}),
      isFalse,
    );
  });

  testWidgets(
    'con el aviso pendiente se muestra antes de la app y se acusa recibo',
    (tester) async {
      String? versionAcusada;
      await pumpApp(
        tester,
        size: const Size(400, 900),
        client: clientReturning((http.Request request) {
          final ruta = request.url.path;
          if (ruta.endsWith('/auth/login')) {
            return _loginConAvisoPendiente();
          }
          if (ruta.endsWith('/auth/aviso-privacidad')) {
            return http.Response(jsonEncode(_aviso), 200);
          }
          if (ruta.endsWith('/auth/aviso-privacidad/acuse')) {
            versionAcusada =
                (jsonDecode(request.body) as Map<String, dynamic>)['version']
                    as String;
            return http.Response('{"data":{}}', 200);
          }
          return http.Response('{"data":null}', 200);
        }),
      );

      await iniciarSesion(tester);

      expect(find.byType(AvisoPrivacidadScreen), findsOneWidget);
      expect(find.text('Qué datos se recolectan'), findsOneWidget);
      expect(find.byType(DriverShellScreen), findsNothing);

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(versionAcusada, '2026-12-10');
      expect(find.byType(AvisoPrivacidadScreen), findsNothing);
    },
  );
}
