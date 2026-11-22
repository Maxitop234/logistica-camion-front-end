import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers.dart';
import '../../navegacion/domain/geo.dart';
import '../../rutas/domain/ruta_activa.dart';

const String _modoKey = 'demo_ubicacion_modo';
const String _latKey = 'demo_ubicacion_lat';
const String _lngKey = 'demo_ubicacion_lng';

/// Punto inicial en Temuco (Plaza Aníbal Pinto) al elegir modo mapa en demo.
const GeoPunto puntoPruebaTemucoDefault = GeoPunto(-38.7359, -72.5904);

/// Fuente de ubicación para el chofer en ambiente de demostración.
enum ModoUbicacionPrueba { gpsReal, puntoMapa }

class UbicacionPruebaState {
  const UbicacionPruebaState({
    required this.modo,
    this.punto = puntoPruebaTemucoDefault,
  });

  final ModoUbicacionPrueba modo;
  final GeoPunto punto;

  bool get usaPuntoMapa =>
      AppConfig.demoMode && modo == ModoUbicacionPrueba.puntoMapa;

  UbicacionPruebaState copyWith({ModoUbicacionPrueba? modo, GeoPunto? punto}) =>
      UbicacionPruebaState(modo: modo ?? this.modo, punto: punto ?? this.punto);
}

final ubicacionPruebaProvider =
    NotifierProvider<UbicacionPruebaNotifier, UbicacionPruebaState>(
      UbicacionPruebaNotifier.new,
    );

/// Preferencia de «Ubicación de prueba» del chofer.
///
/// Fuera del modo demostración (`AppConfig.demoMode == false`) siempre opera
/// con GPS real y no persiste ni activa simulación alguna.
class UbicacionPruebaNotifier extends Notifier<UbicacionPruebaState> {
  @override
  UbicacionPruebaState build() {
    if (!AppConfig.demoMode) {
      return const UbicacionPruebaState(modo: ModoUbicacionPrueba.gpsReal);
    }
    final prefs = ref.watch(sharedPreferencesProvider);
    final modo = prefs.getString(_modoKey) == 'punto_mapa'
        ? ModoUbicacionPrueba.puntoMapa
        : ModoUbicacionPrueba.gpsReal;
    final lat = prefs.getDouble(_latKey);
    final lng = prefs.getDouble(_lngKey);
    final guardado = (lat != null && lng != null) ? GeoPunto(lat, lng) : null;
    final punto = guardado != null && coordenadaValida(guardado)
        ? guardado
        : puntoPruebaTemucoDefault;
    return UbicacionPruebaState(modo: modo, punto: punto);
  }

  void seleccionarModo(ModoUbicacionPrueba modo) {
    if (!AppConfig.demoMode) {
      return;
    }
    state = state.copyWith(modo: modo);
    final prefs = ref.read(sharedPreferencesProvider);
    unawaited(
      prefs.setString(
        _modoKey,
        modo == ModoUbicacionPrueba.puntoMapa ? 'punto_mapa' : 'gps_real',
      ),
    );
    if (modo == ModoUbicacionPrueba.puntoMapa) {
      unawaited(prefs.setDouble(_latKey, state.punto.latitud));
      unawaited(prefs.setDouble(_lngKey, state.punto.longitud));
    }
  }

  /// Actualiza el punto simulado sin cambiar de modo ni guardarlo (lo usa el
  /// simulador de recorrido, que lo mueve cada segundo).
  void moverPunto(GeoPunto punto) {
    if (!AppConfig.demoMode) {
      return;
    }
    state = state.copyWith(punto: punto);
  }

  void fijarPunto(GeoPunto punto) {
    if (!AppConfig.demoMode) {
      return;
    }
    state = UbicacionPruebaState(
      modo: ModoUbicacionPrueba.puntoMapa,
      punto: punto,
    );
    final prefs = ref.read(sharedPreferencesProvider);
    unawaited(prefs.setString(_modoKey, 'punto_mapa'));
    unawaited(prefs.setDouble(_latKey, punto.latitud));
    unawaited(prefs.setDouble(_lngKey, punto.longitud));
  }
}
