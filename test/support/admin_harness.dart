import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'pump_app.dart';

/// Peticiones recibidas por el servidor simulado: "METODO /ruta" y su cuerpo.
class RequestLog {
  final List<String> lines = <String>[];
  final List<Map<String, dynamic>> bodies = <Map<String, dynamic>>[];
}

http.Response jsonResponse(Object? body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: const <String, String>{
    'content-type': 'application/json; charset=utf-8',
  },
);

/// Abre la app con sesión de administrador y navega a la sección [seccion].
Future<RequestLog> pumpAdminSection(
  WidgetTester tester,
  String seccion,
  http.Response Function(String metodo, String ruta) handler, {
  List<Override> overrides = const <Override>[],
  Duration? intervaloPollingFlota,
  Size size = const Size(1200, 900),
  Map<String, Object> prefs = const <String, Object>{},
}) async {
  final log = RequestLog();
  await pumpApp(
    tester,
    overrides: overrides,
    intervaloPollingFlota: intervaloPollingFlota,
    size: size,
    client: MockClient((http.Request r) async {
      final ruta = r.url.path.replaceFirst('/api/v1', '');
      log.lines.add(
        '${r.method} $ruta${r.url.hasQuery ? '?${r.url.query}' : ''}',
      );
      // Las subidas multipart no son JSON.
      if (r.body.isNotEmpty &&
          !(r.headers['content-type'] ?? '').startsWith('multipart/')) {
        log.bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
      }
      return handler(r.method, ruta);
    }),
    prefs: <String, Object>{
      'auth_token': '1|abc',
      'auth_role': 'administrador',
      'auth_email': 'admin@ecoruta.test',
      ...prefs,
    },
  );
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationRail),
      matching: find.text(seccion),
    ),
  );
  await tester.pumpAndSettle();
  return log;
}
