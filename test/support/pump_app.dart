import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/features/driver/data/permiso_notificaciones.dart';
import 'package:logistica_camion_front_end/core/database/app_database.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/driver/data/gps_location_source.dart';
import 'package:logistica_camion_front_end/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sesion_prueba.dart';

/// Fuente de ubicación GPS determinista para pruebas sin canales nativos.
class FakeGpsLocationSource implements GpsLocationSource {
  FakeGpsLocationSource({
    this.permiso = EstadoPermisoGps.permitido,
    this.lecturaInicial,
    Stream<LecturaGps>? stream,
  }) : _stream = stream ?? const Stream<LecturaGps>.empty();

  EstadoPermisoGps permiso;
  LecturaGps? lecturaInicial;
  final Stream<LecturaGps> _stream;
  bool ajustesAbiertos = false;

  @override
  Future<EstadoPermisoGps> verificarYSolicitarPermiso() async => permiso;

  @override
  Future<bool> tienePermiso() async => permiso == EstadoPermisoGps.permitido;

  @override
  Future<bool> abrirAjustes() async {
    ajustesAbiertos = true;
    return true;
  }

  @override
  Stream<LecturaGps> iniciarSeguimiento({required Duration intervalo}) =>
      _stream;

  @override
  Future<LecturaGps?> obtenerActual() async => lecturaInicial;
}

/// PNG transparente de 1×1 para pruebas de mapa sin red.
final Uint8List _teselaTransparente = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// Proveedor de teselas en memoria para pruebas (sin peticiones HTTP).
class _MemoriaTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) => MemoryImage(_teselaTransparente);
}

/// Respuesta de login válida del backend para el [role] indicado.
http.Response loginOk(
  String role, {
  String nombre = 'Usuario Ejemplo',
  int id = 1,
}) => http.Response(
  jsonEncode(<String, Object?>{
    'token': '1|abc',
    'token_type': 'Bearer',
    'role': role,
    'user': <String, Object?>{
      'id': id,
      'email': '$role@ecoruta.test',
      'role': role,
      'perfil': <String, Object?>{'nombre': nombre},
    },
  }),
  200,
);

/// Base Drift en memoria para pruebas.
AppDatabase memoryDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

/// Como en web o escritorio: el permiso no aplica (el canal nativo no responde
/// en los tests).
class _SinPermisoDeNotificaciones implements PermisoNotificaciones {
  @override
  Future<bool?> activas() async => null;

  @override
  Future<bool?> solicitar() async => null;
}

/// Monta [EcoRutaApp] con preferencias, cliente HTTP y base local simulados.
/// Sin [database] se usa una base en memoria nueva; pasar una permite
/// conservar la cola offline o la ruta guardada entre dos montajes.
Future<void> pumpApp(
  WidgetTester tester, {
  required http.Client client,
  Map<String, Object> prefs = const <String, Object>{},
  Size size = const Size(1200, 900),
  AppDatabase? database,
  Duration? intervaloPollingRuta,
  Duration? intervaloPollingFlota,
  Duration? intervaloGpsChofer,
  GpsLocationSource? gpsLocationSource,
  AbrirGpsExterno? abrirGpsExterno,
  PermisoNotificaciones? notificaciones,
  List<Override> overrides = const <Override>[],
}) async {
  // Toda sesión guardada trae el id de su usuario (lo usa la cola offline).
  SharedPreferences.setMockInitialValues(<String, Object>{
    if (prefs.containsKey('auth_token') && !prefs.containsKey('auth_user_id'))
      'auth_user_id': 1,
    ...prefs,
  });
  final sharedPrefs = await SharedPreferences.getInstance();
  final sesion = await sesionDePrueba(sharedPrefs);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  // Las flechas animadas del mapa se repiten sin fin: se apagan para que
  // `pumpAndSettle` termine (en la app real respetan esta misma preferencia).
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        almacenSesionProvider.overrideWithValue(sesion),
        httpClientProvider.overrideWithValue(client),
        mapTileProviderProvider.overrideWithValue(_MemoriaTileProvider()),
        intervaloPollingRutaChoferProvider.overrideWithValue(
          intervaloPollingRuta,
        ),
        intervaloPollingFlotaProvider.overrideWithValue(intervaloPollingFlota),
        intervaloGpsChoferProvider.overrideWithValue(intervaloGpsChofer),
        gpsLocationSourceProvider.overrideWithValue(
          gpsLocationSource ?? FakeGpsLocationSource(),
        ),
        permisoNotificacionesProvider.overrideWithValue(
          notificaciones ?? _SinPermisoDeNotificaciones(),
        ),
        abrirGpsExternoProvider.overrideWithValue(
          abrirGpsExterno ?? (_, _, _) async => true,
        ),
        pdfViewerBuilderProvider.overrideWithValue(
          (BuildContext context, Uint8List bytes, String sourceName) => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Vista previa PDF · ${bytes.length} bytes',
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ),
        appDatabaseProvider.overrideWith((Ref ref) {
          if (database != null) {
            return database;
          }
          final db = memoryDatabase();
          ref.onDispose(db.close);
          return db;
        }),
        ...overrides,
      ],
      child: const EcoRutaApp(),
    ),
  );
  await tester.pumpAndSettle();
}

MockClient clientReturning(http.Response Function(http.Request) handler) =>
    MockClient((http.Request request) async => handler(request));
