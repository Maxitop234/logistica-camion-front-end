import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

/// Resultado de la verificación y solicitud de permisos de ubicación.
enum EstadoPermisoGps {
  permitido,
  denegado,
  denegadoPermanente,
  servicioDesactivado,
  noDisponible,
}

/// Lectura puntual de GPS con velocidad ya convertida a km/h.
class LecturaGps {
  const LecturaGps({
    required this.latitud,
    required this.longitud,
    required this.velocidadKmh,
    this.precisionM,
    required this.capturadoEn,
    this.simulado = false,
  });

  final double latitud;
  final double longitud;
  final double velocidadKmh;
  final double? precisionM;
  final DateTime capturadoEn;
  final bool simulado;
}

/// Abstracción de origen de ubicación para inyectar `geolocator` en producción
/// y dobles deterministas en pruebas sin canales nativos.
abstract class GpsLocationSource {
  Future<EstadoPermisoGps> verificarYSolicitarPermiso();

  /// `true` si ya hay GPS y permiso, sin preguntar nada al usuario.
  Future<bool> tienePermiso();

  Future<bool> abrirAjustes();

  Stream<LecturaGps> iniciarSeguimiento({required Duration intervalo});

  Future<LecturaGps?> obtenerActual();
}

/// Implementación multiplataforma basada en `geolocator`.
///
/// En Android activa un *Foreground Service* con notificación persistente de
/// GPS activo mientras la ruta está en curso, permitiendo transmisión con la
/// pantalla bloqueada o la app en segundo plano.
class GeolocatorLocationSource implements GpsLocationSource {
  const GeolocatorLocationSource();

  static double _velocidadKmhDesdeMs(double speedMs) {
    if (!speedMs.isFinite || speedMs < 0) {
      return 0;
    }
    return (speedMs * 3.6).clamp(0.0, 300.0);
  }

  static LecturaGps _mapear(Position p) => LecturaGps(
    latitud: p.latitude,
    longitud: p.longitude,
    velocidadKmh: _velocidadKmhDesdeMs(p.speed),
    precisionM: p.accuracy.isFinite && p.accuracy >= 0 ? p.accuracy : null,
    capturadoEn: p.timestamp.toUtc(),
  );

  LocationSettings _settings(Duration intervalo) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
        intervalDuration: intervalo,
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'EcoRuta · GPS activo en ruta',
          notificationText:
              'Transmitiendo posición mientras la ruta está en curso.',
          enableWakeLock: true,
        ),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 0,
    );
  }

  @override
  Future<EstadoPermisoGps> verificarYSolicitarPermiso() async {
    try {
      final habilitado = await Geolocator.isLocationServiceEnabled();
      if (!habilitado) {
        return EstadoPermisoGps.servicioDesactivado;
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      return switch (permiso) {
        LocationPermission.always ||
        LocationPermission.whileInUse => EstadoPermisoGps.permitido,
        LocationPermission.deniedForever => EstadoPermisoGps.denegadoPermanente,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine => EstadoPermisoGps.denegado,
      };
    } on MissingPluginException {
      return EstadoPermisoGps.noDisponible;
    } on UnsupportedError {
      return EstadoPermisoGps.noDisponible;
    } catch (_) {
      return EstadoPermisoGps.noDisponible;
    }
  }

  @override
  Future<bool> tienePermiso() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return false;
      }
      final permiso = await Geolocator.checkPermission();
      return permiso == LocationPermission.always ||
          permiso == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> abrirAjustes() async {
    try {
      final abrioApp = await Geolocator.openAppSettings();
      if (abrioApp) {
        return true;
      }
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<LecturaGps> iniciarSeguimiento({required Duration intervalo}) {
    try {
      return Geolocator.getPositionStream(
        locationSettings: _settings(intervalo),
      ).map(_mapear);
    } on MissingPluginException {
      return const Stream<LecturaGps>.empty();
    } on UnsupportedError {
      return const Stream<LecturaGps>.empty();
    }
  }

  @override
  Future<LecturaGps?> obtenerActual() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      return _mapear(pos);
    } catch (_) {
      return null;
    }
  }
}
