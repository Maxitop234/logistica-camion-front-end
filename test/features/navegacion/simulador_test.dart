import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/config/app_config.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/driver/application/location_broadcaster_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/application/ruta_activa_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/application/ubicacion_prueba_notifier.dart';
import 'package:logistica_camion_front_end/features/navegacion/application/navegacion_notifier.dart';
import 'package:logistica_camion_front_end/features/navegacion/application/simulador_notifier.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/planta.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'osrm_fixture.dart';
import '../../support/sesion_prueba.dart';

class _RutaFalsa extends RutaActivaNotifier {
  @override
  Future<JornadaChofer> build() async => const JornadaChofer(
    ruta: RutaActiva(
      id: 1,
      fechaProgramada: '2026-11-22',
      estado: EstadoRuta.enCurso,
      paradas: <Parada>[
        Parada(
          id: 1,
          puntoId: 101,
          orden: 1,
          nombre: 'Parada 1',
          direccion: '',
          ubicacion: destinoEjemplo,
          estadoLlenadoInicial: EstadoLlenado.lleno,
          estado: EstadoParada.pendiente,
        ),
      ],
    ),
  );
}

class _GpsFalso extends LocationBroadcasterNotifier {
  final List<GeoPunto> enviados = <GeoPunto>[];

  @override
  TransmisionGps? build() =>
      const TransmisionGps(estado: EstadoTransmisionGps.activo);

  void poner(GeoPunto p) => state = state!.copyWith(posicion: p);

  @override
  Future<void> emitirPosicionSimulada(
    GeoPunto punto, {
    double velocidadKmh = 0,
  }) async {
    enviados.add(punto);
    poner(punto);
  }
}

Future<void> _esperar() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  Future<ProviderContainer> crear() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        almacenSesionProvider.overrideWithValue(await sesionDePrueba(prefs)),
        httpClientProvider.overrideWithValue(OsrmFalso().cliente),
        rutaActivaProvider.overrideWith(_RutaFalsa.new),
        locationBroadcasterProvider.overrideWith(_GpsFalso.new),
        intervaloSimuladorProvider.overrideWithValue(null),
      ],
    );
    addTearDown(c.dispose);
    await c.read(rutaActivaProvider.future);
    c.listen(navegacionProvider, (_, _) {});
    c.listen(simuladorUbicacionProvider, (_, _) {});
    return c;
  }

  test('fuera del modo demostración el simulador no hace nada', () async {
    if (AppConfig.demoMode) {
      return;
    }
    final c = await crear();
    final sim = c.read(simuladorUbicacionProvider.notifier);
    await sim.colocar(plantaTerranova);
    sim.alternarRecorrido();
    expect(c.read(simuladorUbicacionProvider).recorriendo, isFalse);
    expect(c.read(ubicacionPruebaProvider).usaPuntoMapa, isFalse);
    expect(
      (c.read(locationBroadcasterProvider.notifier) as _GpsFalso).enviados,
      isEmpty,
    );
  });

  test('en demo mueve el camión por el tramo y espera a la parada', () async {
    final c = await crear();
    final gps = c.read(locationBroadcasterProvider.notifier) as _GpsFalso
      ..poner(const GeoPunto(-38.70, -72.60));
    await _esperar();
    final sim = c.read(simuladorUbicacionProvider.notifier)
      ..alternarRecorrido()
      ..cambiarVelocidad(20);
    expect(c.read(simuladorUbicacionProvider).velocidad, 20);

    await sim.avanzar(const Duration(seconds: 1));
    await _esperar();
    // 30 km/h x20 = ~167 m en 1 s.
    expect(c.read(navegacionProvider).progresoM, closeTo(167, 15));
    expect(gps.enviados, isNotEmpty);

    for (var i = 0; i < 6; i++) {
      await sim.avanzar(const Duration(seconds: 1));
      await _esperar();
    }
    // Llega y se queda en la parada hasta que el chofer la marque.
    expect(c.read(navegacionProvider).llegando, isTrue);
    final cantidad = gps.enviados.length;
    await sim.avanzar(const Duration(seconds: 1));
    expect(gps.enviados.last, gps.enviados[cantidad - 1]);
  }, skip: !AppConfig.demoMode);
}
