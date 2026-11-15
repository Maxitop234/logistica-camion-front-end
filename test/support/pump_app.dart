import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Respuesta de login válida del backend para el [role] indicado.
http.Response loginOk(String role, {String nombre = 'Usuario Ejemplo'}) =>
    http.Response(
      jsonEncode(<String, Object?>{
        'token': '1|abc',
        'token_type': 'Bearer',
        'role': role,
        'user': <String, Object?>{
          'id': 1,
          'email': '$role@ecoruta.test',
          'role': role,
          'perfil': <String, Object?>{'nombre': nombre},
        },
      }),
      200,
    );

/// Monta [EcoRutaApp] con preferencias y cliente HTTP simulados.
Future<void> pumpApp(
  WidgetTester tester, {
  required http.Client client,
  Map<String, Object> prefs = const <String, Object>{},
  Size size = const Size(1200, 900),
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sharedPrefs = await SharedPreferences.getInstance();
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        httpClientProvider.overrideWithValue(client),
      ],
      child: const EcoRutaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

MockClient clientReturning(http.Response Function(http.Request) handler) =>
    MockClient((http.Request request) async => handler(request));
