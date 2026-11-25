import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/driver/application/location_broadcaster_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/application/ruta_activa_notifier.dart';
import 'package:logistica_camion_front_end/features/navegacion/application/navegacion_notifier.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import 'osrm_fixture.dart';

Parada _parada(int id, int orden, GeoPunto ubicacion) => Parada(
  id: id,
  puntoId: id + 100,
  orden: orden,
  nombre: 'Parada $orden',
  direccion: '',
  ubicacion: ubicacion,
  estadoLlenadoInicial: EstadoLlenado.lleno,
  estado: EstadoParada.pendiente,
);

class _RutaFalsa extends RutaActivaNotifier {
  @override
  Future<JornadaChofer> build() async => JornadaChofer(
    ruta: RutaActiva(
      id: 1,
      fechaProgramada: '2026-11-22',
      estado: EstadoRuta.enCurso,
      paradas: <Parada>[
        _parada(1, 1, destinoEjemplo),
        _parada(2, 2, const GeoPunto(-38.71, -72.58)),
      ],
    ),
  );

  @override
  Future<void> marcarRecolectada(Parada parada, {String? observaciones}) async {
    final ruta = state.value!.ruta!;
    state = AsyncData<JornadaChofer>(
      JornadaChofer(
        ruta: ruta.copyWith(
          paradas: <Parada>[
            for (final Parada p in ruta.paradas)
              p.id == parada.id
                  ? p.marcarRecolectada(
                      hora: DateTime(2026, 11, 22),
                      pendienteSincronizar: false,
                    )
                  : p,
          ],
        ),
      ),
    );
  }
}

class _GpsFalso extends LocationBroadcasterNotifier {
  @override
  TransmisionGps? build() =>
      const TransmisionGps(estado: EstadoTransmisionGps.activo);

  void poner(GeoPunto p) => state = state!.copyWith(posicion: p);
}

Future<void> _esperar() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late OsrmFalso osrm;
  late DateTime reloj;
  late ProviderContainer c;

  Future<void> mover(GeoPunto p) async {
    (c.read(locationBroadcasterProvider.notifier) as _GpsFalso).poner(p);
    await _esperar();
  }

  Future<void> preparar({bool alternativa = false, bool peaje = false}) async {
    osrm = OsrmFalso(alternativa: alternativa, peaje: peaje);
    reloj = DateTime(2026, 11, 22, 10);
    c = ProviderContainer(
      overrides: [
        httpClientProvider.overrideWithValue(osrm.cliente),
        rutaActivaProvider.overrideWith(_RutaFalsa.new),
        locationBroadcasterProvider.overrideWith(_GpsFalso.new),
        relojNavegacionProvider.overrideWithValue(() => reloj),
      ],
    );
    addTearDown(c.dispose);
    await c.read(rutaActivaProvider.future);
    c.listen(navegacionProvider, (_, _) {});
  }

  test('pide la ruta a la próxima parada y ofrece alternativas', () async {
    await preparar(alternativa: true, peaje: true);
    await mover(const GeoPunto(-38.70, -72.60));

    final nav = c.read(navegacionProvider);
    expect(osrm.pedidos, hasLength(1));
    expect(nav.tramo, isNotNull);
    expect(nav.alternativas, hasLength(2));
    expect(nav.mostrarAlternativas, isTrue);
    expect(nav.tramo!.incluyePeaje, isTrue);
    expect(nav.tramo!.tieneAccesoAPie, isTrue);

    // Elegir la más corta (sin peaje) confirma la elección.
    c.read(navegacionProvider.notifier).elegirAlternativa(1);
    expect(c.read(navegacionProvider).tramo!.etiqueta, 'Más corta');
    expect(c.read(navegacionProvider).tramo!.incluyePeaje, isFalse);
    expect(c.read(navegacionProvider).mostrarAlternativas, isFalse);
  });

  test(
    'avanza por el tramo, y las alternativas se ocultan al avanzar',
    () async {
      await preparar(alternativa: true);
      await mover(const GeoPunto(-38.70, -72.60));
      await mover(const GeoPunto(-38.70, -72.5975));
      expect(c.read(navegacionProvider).progresoM, closeTo(217, 10));
      expect(c.read(navegacionProvider).mostrarAlternativas, isFalse);
      expect(c.read(navegacionProvider).fueraDeRuta, isFalse);
    },
  );

  test('desvío: 2 lecturas fuera y recálculo limitado a 1 cada 15 s', () async {
    await preparar();
    await mover(const GeoPunto(-38.70, -72.60));
    expect(osrm.pedidos, hasLength(1));

    // ~110 m al norte de la calle.
    const desviado = GeoPunto(-38.699, -72.5975);
    await mover(desviado);
    expect(c.read(navegacionProvider).lecturasFuera, 1);
    expect(osrm.pedidos, hasLength(1), reason: 'una lectura no basta');

    reloj = reloj.add(const Duration(seconds: 5));
    await mover(const GeoPunto(-38.699, -72.5974));
    expect(
      osrm.pedidos,
      hasLength(1),
      reason: 'faltan 15 s desde la última consulta',
    );

    reloj = reloj.add(const Duration(seconds: 11));
    await mover(const GeoPunto(-38.699, -72.5973));
    expect(osrm.pedidos, hasLength(2));
    // Recalcula desde la posición actual hasta la próxima parada pendiente.
    final url = osrm.pedidos.last.path;
    expect(url, contains('-72.597300,-38.699000;-72.590000,-38.700200'));
    // Sale en el sentido en que avanza el camión (hacia el este), sin media vuelta.
    expect(osrm.pedidos.last.queryParameters['bearings'], '90,45;');
    expect(osrm.pedidos.last.queryParameters['continue_straight'], 'true');
    final nav = c.read(navegacionProvider);
    expect(nav.recalculos, 1);
    expect(nav.fueraDeRuta, isFalse);
    expect(nav.mostrarAlternativas, isFalse);
  });

  test(
    'a 50 m de la parada marca llegada y, al recolectar, sigue con la próxima',
    () async {
      await preparar();
      await mover(const GeoPunto(-38.70, -72.60));
      expect(c.read(navegacionProvider).llegando, isFalse);

      await mover(const GeoPunto(-38.7001, -72.5905));
      expect(c.read(navegacionProvider).llegando, isTrue);
      expect(c.read(navegacionProvider).llegadaPospuesta, isFalse);

      c.read(navegacionProvider.notifier).posponerLlegada();
      expect(c.read(navegacionProvider).llegadaPospuesta, isTrue);

      await c.read(navegacionProvider.notifier).marcarRecolectadaYSeguir();
      await _esperar();
      expect(osrm.pedidos, hasLength(2));
      expect(osrm.pedidos.last.path, contains('-72.580000,-38.710000'));
      // Sin rumbo conocido al partir; tras la parada sigue en el sentido de
      // llegada (este) para rodear la manzana en vez de dar media vuelta.
      expect(osrm.pedidos.first.queryParameters, isNot(contains('bearings')));
      expect(osrm.pedidos.last.queryParameters['bearings'], '90,45;');
      expect(c.read(navegacionProvider).paradaId, 2);
      expect(c.read(navegacionProvider).llegadaPospuesta, isFalse);
    },
  );

  test(
    'si no hay calle con ese sentido junto al camión, pide sin rumbo',
    () async {
      await preparar();
      await mover(const GeoPunto(-38.70, -72.60));
      await mover(const GeoPunto(-38.7001, -72.5905));
      osrm.rechazaRumbo = true;
      await c.read(navegacionProvider.notifier).marcarRecolectadaYSeguir();
      await _esperar();

      expect(osrm.pedidos, hasLength(3));
      expect(osrm.pedidos[1].queryParameters, contains('bearings'));
      expect(osrm.pedidos[2].queryParameters, isNot(contains('bearings')));
      expect(c.read(navegacionProvider).paradaId, 2);
      expect(c.read(navegacionProvider).tramo, isNotNull);
      expect(c.read(navegacionProvider).error, isNull);
    },
  );

  test('si OSRM falla muestra el error y se puede reintentar', () async {
    await preparar();
    osrm.caido = true;
    await mover(const GeoPunto(-38.70, -72.60));
    expect(c.read(navegacionProvider).tramo, isNull);
    expect(c.read(navegacionProvider).error, isNotNull);

    osrm.caido = false;
    await c.read(navegacionProvider.notifier).reintentar();
    expect(c.read(navegacionProvider).tramo, isNotNull);
    expect(c.read(navegacionProvider).error, isNull);
  });
}
