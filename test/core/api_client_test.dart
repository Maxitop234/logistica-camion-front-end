import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/api/api_client.dart';

ApiClient _client(MockClient mock, {void Function()? onUnauthorized}) =>
    ApiClient(
      client: mock,
      token: () => '1|abc',
      onUnauthorized: onUnauthorized ?? () {},
    );

void main() {
  test('envía el token Bearer y decodifica el JSON', () async {
    late http.Request enviada;
    final api = _client(
      MockClient((http.Request r) async {
        enviada = r;
        return http.Response('{"ok":true}', 200);
      }),
    );

    final json = await api.send('GET', '/camiones') as Map<String, dynamic>;

    expect(json['ok'], isTrue);
    expect(enviada.headers['Authorization'], 'Bearer 1|abc');
    expect(enviada.url.path, '/api/v1/camiones');
  });

  test('204 devuelve null', () async {
    final api = _client(MockClient((_) async => http.Response('', 204)));

    expect(await api.send('DELETE', '/camiones/1'), isNull);
  });

  test('401 cierra la sesión y lanza ApiException', () async {
    var cerrada = false;
    final api = _client(
      MockClient((_) async => http.Response('{}', 401)),
      onUnauthorized: () => cerrada = true,
    );

    await expectLater(
      api.send('GET', '/camiones'),
      throwsA(isA<ApiException>()),
    );
    expect(cerrada, isTrue);
  });

  test('422 une los errores de validación en el mensaje', () async {
    final api = _client(
      MockClient(
        (_) async => http.Response(
          '{"message":"x","errors":{"rut":["El RUT no es válido."],"email":["Correo en uso."]}}',
          422,
        ),
      ),
    );

    await expectLater(
      api.send('POST', '/choferes', body: <String, Object?>{}),
      throwsA(
        isA<ApiException>().having(
          (ApiException e) => e.message,
          'message',
          'El RUT no es válido.\nCorreo en uso.',
        ),
      ),
    );
  });

  test('un fallo de red lanza ApiException', () async {
    final api = _client(
      MockClient((_) async => throw http.ClientException('sin red')),
    );

    await expectLater(
      api.send('GET', '/camiones'),
      throwsA(isA<ApiException>()),
    );
  });

  testWidgets('una petición colgada termina con ApiException sin código', (
    WidgetTester tester,
  ) async {
    final api = _client(MockClient((_) => Completer<http.Response>().future));
    ApiException? error;
    unawaited(
      api.send('GET', '/camiones').then<void>((_) {}).catchError((Object e) {
        error = e as ApiException;
      }),
    );
    await tester.pump(tiempoLimitePeticion + const Duration(seconds: 1));
    expect(error, isNotNull);
    expect(error!.statusCode, isNull);
  });
}
