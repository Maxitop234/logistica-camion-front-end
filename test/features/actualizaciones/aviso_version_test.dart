import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/actualizaciones/application/aviso_version.dart';
import 'package:logistica_camion_front_end/features/actualizaciones/domain/version_publicada.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';

const String _enlace =
    'https://github.com/nelsonpt-sys/ecoruta-releases/releases/download';

http.Response _release(String version) => http.Response(
  jsonEncode(<String, Object?>{
    'tag_name': 'v$version',
    'assets': <Object?>[
      <String, Object?>{
        'browser_download_url':
            '$_enlace/v$version/ecoruta-chofer-$version.apk',
      },
    ],
  }),
  200,
);

Future<ProviderContainer> _contenedor(http.Client cliente) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final contenedor = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
      httpClientProvider.overrideWithValue(cliente),
      versionInstaladaProvider.overrideWithValue('1.2.0'),
    ],
  );
  addTearDown(contenedor.dispose);
  return contenedor;
}

Future<VersionPublicada?> _buscar(String publicada) async {
  final c = await _contenedor(MockClient((_) async => _release(publicada)));
  return c.read(buscarVersionNuevaProvider)();
}

void main() {
  test('ofrece solo una versión mayor', () async {
    expect((await _buscar('1.10.0'))?.version, '1.10.0');
    expect(await _buscar('1.2.0'), isNull);
    expect(await _buscar('1.1.9'), isNull);
  });

  test('un error de red no lanza ni gasta la consulta del día', () async {
    var intentos = 0;
    final c = await _contenedor(
      MockClient((_) async {
        if (intentos++ == 0) {
          throw http.ClientException('sin red');
        }
        return _release('2.0.0');
      }),
    );
    final buscar = c.read(buscarVersionNuevaProvider);
    expect(await buscar(), isNull);
    expect((await buscar())?.version, '2.0.0');
    // Ya hubo respuesta: no vuelve a consultar hasta el día siguiente.
    expect(await buscar(), isNull);
    expect(intentos, 2);
  });

  testWidgets('la app del chofer avisa y abre la descarga', (tester) async {
    final abiertos = <Uri>[];
    await pumpApp(
      tester,
      client: MockClient(
        (http.Request r) async => r.url.host == 'api.github.com'
            ? _release('2.0.0')
            : http.Response('{"data":[]}', 200),
      ),
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
      },
      overrides: [
        versionInstaladaProvider.overrideWithValue('1.0.0'),
        abrirEnlaceExternoProvider.overrideWithValue((Uri uri) async {
          abiertos.add(uri);
          return true;
        }),
      ],
    );
    expect(find.text('Hay una versión nueva (2.0.0)'), findsOneWidget);
    expect(find.text('Más tarde'), findsOneWidget);
    await tester.tap(find.text('Descargar'));
    await tester.pumpAndSettle();
    expect(abiertos.single.path, endsWith('ecoruta-chofer-2.0.0.apk'));
  });
}
