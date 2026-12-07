import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/actualizaciones/application/aviso_version.dart';
import 'package:logistica_camion_front_end/features/actualizaciones/domain/version_publicada.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/pump_app.dart';
import '../../support/sesion_prueba.dart';

const String _enlace =
    'https://github.com/nelsonpt-sys/ecoruta-releases/releases/download';

http.Response _release(String version, {String? notas}) => http.Response.bytes(
  utf8.encode(
    jsonEncode(<String, Object?>{
      'body': notas,
      'tag_name': 'v$version',
      'assets': <Object?>[
        <String, Object?>{
          'browser_download_url':
              '$_enlace/v$version/ecoruta-chofer-$version.apk',
        },
      ],
    }),
  ),
  200,
);

Future<ProviderContainer> _contenedor(http.Client cliente) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final contenedor = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await SharedPreferences.getInstance(),
      ),
      almacenSesionProvider.overrideWithValue(
        await sesionDePrueba(await SharedPreferences.getInstance()),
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

  Future<void> abrirAcercaDe(
    WidgetTester tester,
    Future<http.Response> Function() github,
  ) async {
    await pumpApp(
      tester,
      client: MockClient(
        (http.Request r) async => r.url.host == 'api.github.com'
            ? await github()
            : http.Response('{"data":[]}', 200),
      ),
      prefs: <String, Object>{
        'auth_token': '1|abc',
        'auth_role': 'chofer',
        'auth_email': 'chofer@ecoruta.test',
        // La revisión automática de hoy ya se hizo.
        claveUltimaConsultaVersion: DateTime.now().millisecondsSinceEpoch,
      },
      overrides: [
        versionInstaladaProvider.overrideWithValue('1.1.1'),
        numeroCompilacionProvider.overrideWithValue('3'),
      ],
    );
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expect(find.text('Versión 1.1.1 (3)'), findsOneWidget);
    await tester.ensureVisible(find.text('Buscar actualizaciones'));
    await tester.pumpAndSettle();
  }

  testWidgets('buscar ignora el límite diario y no admite dos pulsaciones', (
    tester,
  ) async {
    var consultas = 0;
    final respuesta = Completer<http.Response>();
    await abrirAcercaDe(tester, () {
      consultas++;
      return respuesta.future;
    });
    expect(consultas, 0);

    await tester.tap(find.text('Buscar actualizaciones'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Buscar actualizaciones'));
    await tester.pump();
    expect(consultas, 1);

    respuesta.complete(_release('2.0.0', notas: '- **Cambio** visible'));
    await tester.pumpAndSettle();
    expect(find.text('Hay una versión nueva (2.0.0)'), findsOneWidget);
    expect(find.text('- Cambio visible'), findsOneWidget);
    expect(find.text('Descargar'), findsOneWidget);
    expect(find.text('Más tarde'), findsOneWidget);
  });

  testWidgets('buscar con la misma versión lo dice', (tester) async {
    await abrirAcercaDe(tester, () async => _release('1.1.1'));
    await tester.tap(find.text('Buscar actualizaciones'));
    await tester.pumpAndSettle();
    expect(find.text('Tienes la última versión (1.1.1)'), findsOneWidget);
  });

  testWidgets('buscar sin red o con GitHub caído lo dice', (tester) async {
    var consultas = 0;
    await abrirAcercaDe(tester, () async {
      if (consultas++ == 0) {
        throw http.ClientException('sin red');
      }
      return http.Response('', 503);
    });
    const mensaje =
        'No se pudo comprobar. Revisa tu conexión e inténtalo de nuevo';
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Buscar actualizaciones'));
      await tester.pumpAndSettle();
      expect(find.text(mensaje), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }
    expect(consultas, 2);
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
