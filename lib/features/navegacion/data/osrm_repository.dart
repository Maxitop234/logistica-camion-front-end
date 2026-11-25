import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/providers.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../domain/tramo_navegacion.dart';

/// El servidor de rutas no respondió o no encontró camino.
class NavegacionException implements Exception {
  const NavegacionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Desvío aceptado (±grados) entre el rumbo del camión y la calle de salida.
const int toleranciaRumboGrados = 45;

/// Consulta rutas por calle a OSRM (`steps`, geometría completa en GeoJSON,
/// annotations y alternativas).
class OsrmRepository {
  OsrmRepository(this._client, {String? baseUrl})
    : _base = (baseUrl ?? AppConfig.osrmBaseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client _client;
  final String _base;

  /// Ruta de [origen] a [destino]: la primera es la más rápida; si OSRM
  /// entrega otra con menos distancia, va segunda como "Más corta".
  ///
  /// Con [rumboSalida] (grados, 0 = norte) la ruta parte en el sentido en que
  /// avanza el camión: tras una parada sigue y rodea la manzana en vez de dar
  /// media vuelta en la calle. Con solo origen y destino `continue_straight`
  /// no basta (actúa en paradas intermedias); el rumbo del origen sí lo evita.
  /// Si OSRM no encuentra una calle con ese sentido cerca del origen, se
  /// vuelve a pedir sin rumbo.
  Future<List<TramoNavegacion>> rutaHacia(
    GeoPunto origen,
    GeoPunto destino, {
    double? rumboSalida,
  }) async {
    final rumbo = rumboSalida != null && rumboSalida.isFinite
        ? rumboSalida.round() % 360
        : null;
    var r = await _pedir(origen, destino, rumbo);
    if (rumbo != null && r.statusCode >= 400 && r.statusCode < 500) {
      r = await _pedir(origen, destino, null);
    }
    if (r.statusCode != 200) {
      throw NavegacionException(
        'El servidor de rutas respondió ${r.statusCode}.',
      );
    }
    final json = jsonDecode(r.body) as Map<String, dynamic>;
    if (json['code'] != 'Ok') {
      throw const NavegacionException(
        'No se encontró un camino hasta la parada.',
      );
    }
    final waypoints = json['waypoints'] as List<dynamic>? ?? <dynamic>[];
    final wpDestino = waypoints.length > 1
        ? waypoints[1] as Map<String, dynamic>
        : null;
    final tramos = <TramoNavegacion>[
      for (final Object? ruta
          in (json['routes'] as List<dynamic>? ?? <dynamic>[]))
        ?TramoNavegacion.desdeOsrm(
          ruta! as Map<String, dynamic>,
          destino: destino,
          waypointDestino: wpDestino,
        ),
    ];
    if (tramos.isEmpty) {
      throw const NavegacionException(
        'No se encontró un camino hasta la parada.',
      );
    }
    return elegirAlternativas(tramos);
  }

  Future<http.Response> _pedir(
    GeoPunto origen,
    GeoPunto destino,
    int? rumbo,
  ) async {
    String c(GeoPunto p) =>
        '${p.longitud.toStringAsFixed(6)},${p.latitud.toStringAsFixed(6)}';
    final uri = Uri.parse('$_base/route/v1/driving/${c(origen)};${c(destino)}')
        .replace(
          queryParameters: <String, String>{
            'steps': 'true',
            'overview': 'full',
            'geometries': 'geojson',
            'annotations': 'true',
            'alternatives': '2',
            'continue_straight': 'true',
            if (rumbo != null) 'bearings': '$rumbo,$toleranciaRumboGrados;',
          },
        );
    try {
      return await _client
          .get(uri, headers: <String, String>{'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw const NavegacionException('El servidor de rutas no respondió.');
    } on Object {
      throw const NavegacionException('Sin conexión con el servidor de rutas.');
    }
  }

  /// Deja como máximo 2 tramos: la más rápida y, si es distinta y más corta,
  /// la más corta. Etiqueta cada uno.
  static List<TramoNavegacion> elegirAlternativas(
    List<TramoNavegacion> tramos,
  ) {
    final rapida = tramos.reduce(
      (TramoNavegacion a, TramoNavegacion b) =>
          b.duracionS < a.duracionS ? b : a,
    );
    final corta = tramos.reduce(
      (TramoNavegacion a, TramoNavegacion b) =>
          b.distanciaM < a.distanciaM ? b : a,
    );
    TramoNavegacion con(TramoNavegacion t, String etiqueta) => TramoNavegacion(
      geometria: t.geometria,
      distanciaM: t.distanciaM,
      duracionS: t.duracionS,
      pasos: t.pasos,
      incluyePeaje: t.incluyePeaje,
      etiqueta: etiqueta,
      destinoCalle: t.destinoCalle,
      accesoAPieM: t.accesoAPieM,
      duracionNodos: t.duracionNodos,
    );
    final distintas =
        !identical(rapida, corta) && corta.distanciaM < rapida.distanciaM - 50;
    return <TramoNavegacion>[
      con(rapida, 'Más rápida'),
      if (distintas) con(corta, 'Más corta'),
    ];
  }
}

final osrmRepositoryProvider = Provider<OsrmRepository>(
  (Ref ref) => OsrmRepository(ref.watch(httpClientProvider)),
);
