import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/theme/app_theme.dart';
import 'package:logistica_camion_front_end/features/driver/application/location_broadcaster_notifier.dart';
import 'package:logistica_camion_front_end/features/driver/application/ruta_activa_notifier.dart';
import 'package:logistica_camion_front_end/features/navegacion/presentation/navegacion_screen.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

import 'osrm_fixture.dart';

final Uint8List _tesela = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _Tesela extends TileProvider {
  @override
  ImageProvider<Object> getImage(TileCoordinates c, TileLayer o) =>
      MemoryImage(_tesela);
}

Parada _parada(int id, int orden, GeoPunto u) => Parada(
  id: id,
  puntoId: id + 100,
  orden: orden,
  nombre: 'Parada $orden',
  direccion: '',
  ubicacion: u,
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
  Future<void> marcarRecolectada(
    Parada parada, {
    String? observaciones,
  }) async {}
}

class _GpsFalso extends LocationBroadcasterNotifier {
  @override
  TransmisionGps? build() => const TransmisionGps(
    estado: EstadoTransmisionGps.activo,
    posicion: GeoPunto(-38.70, -72.5995),
  );

  void poner(GeoPunto p) => state = state!.copyWith(posicion: p);
}

void main() {
  Future<ProviderContainer> abrir(
    WidgetTester tester,
    OsrmFalso osrm, {
    List<Uri>? enlaces,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(
      overrides: [
        httpClientProvider.overrideWithValue(osrm.cliente),
        mapTileProviderProvider.overrideWithValue(_Tesela()),
        rutaActivaProvider.overrideWith(_RutaFalsa.new),
        locationBroadcasterProvider.overrideWith(_GpsFalso.new),
        abrirEnlaceExternoProvider.overrideWithValue((Uri u) async {
          enlaces?.add(u);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const NavegacionScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    return container;
  }

  testWidgets('muestra instrucción, barra, alternativas y acceso a pie', (
    tester,
  ) async {
    await abrir(tester, OsrmFalso(alternativa: true));

    expect(find.text('Gira a la derecha en Calle Bulnes'), findsOneWidget);
    expect(find.text('Llegada'), findsOneWidget);
    // Atribución del proveedor de teselas, sin tapar la barra inferior.
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(
      tester.getRect(find.text('© OpenStreetMap contributors')).bottom,
      lessThanOrEqualTo(
        tester.getRect(find.textContaining('2 paradas restantes')).top,
      ),
    );
    expect(find.byIcon(Icons.turn_right_rounded), findsOneWidget);
    expect(find.textContaining('2 paradas restantes'), findsOneWidget);
    // El marcador del acceso a pie queda al final del tramo: se ve al
    // encuadrar la ruta completa.
    await tester.tap(find.byTooltip('Ver ruta completa'));
    await tester.pump(const Duration(milliseconds: 300));
    // Solo ícono: el texto aparece al tocarlo y queda dentro de la pantalla.
    expect(find.text('Acceso a pie / ingreso'), findsNothing);
    await tester.tap(find.byIcon(Icons.directions_walk_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    final etiqueta = tester.getRect(find.text('Acceso a pie / ingreso'));
    final pantalla = tester.getRect(find.byType(Scaffold).first);
    expect(pantalla.contains(etiqueta.topLeft), isTrue);
    expect(pantalla.contains(etiqueta.bottomRight), isTrue);
    // Alternativas con tiempo y km; la más corta no pasa por peaje.
    expect(find.text('Más rápida'), findsOneWidget);
    expect(find.text('Más corta'), findsOneWidget);
    expect(find.text('Incluye peaje'), findsNothing);
  });

  testWidgets('solo anuncia el peaje cuando el tramo lo incluye', (
    tester,
  ) async {
    await abrir(tester, OsrmFalso(peaje: true));
    expect(find.text('Incluye peaje'), findsOneWidget);
  });

  testWidgets('Google Maps lleva todas las paradas pendientes', (tester) async {
    final enlaces = <Uri>[];
    await abrir(tester, OsrmFalso(), enlaces: enlaces);
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Abrir en Google Maps'));
    await tester.pump();
    final q = enlaces.single.queryParameters;
    expect(q['destination'], '-38.710000,-72.580000');
    expect(q['waypoints'], '-38.700200,-72.590000');
  });

  testWidgets('llegada: tarjeta no invasiva que no se cierra sola', (
    tester,
  ) async {
    final c = await abrir(tester, OsrmFalso());
    (c.read(locationBroadcasterProvider.notifier) as _GpsFalso).poner(
      const GeoPunto(-38.7001, -72.5905),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Llegaste: Parada 1'), findsOneWidget);
    expect(find.text('Marcar recolectado e ir a la siguiente'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Llegaste: Parada 1'), findsOneWidget);

    await tester.tap(find.text('Aún no'));
    await tester.pump();
    expect(find.text('Llegaste: Parada 1'), findsNothing);
    expect(find.text('Marcar recolectado'), findsOneWidget);
  });

  testWidgets('al mover el mapa aparece Recentrar', (tester) async {
    await abrir(tester, OsrmFalso());
    expect(find.byTooltip('Recentrar'), findsNothing);
    await tester.drag(find.byType(FlutterMap), const Offset(80, 40));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byTooltip('Recentrar'), findsOneWidget);
    await tester.tap(find.byTooltip('Recentrar'));
    await tester.pump();
    expect(find.byTooltip('Recentrar'), findsNothing);
  });
}
