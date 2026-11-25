import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:logistica_camion_front_end/core/config/mapa_config.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/core/theme/app_theme.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_map.dart';

class _SinRed extends TileProvider {
  @override
  ImageProvider<Object> getImage(TileCoordinates c, TileLayer o) => MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    ),
  );
}

void main() {
  group('MapaConfig.parsearLimites', () {
    test('interpreta sur,oeste,norte,este', () {
      final b = MapaConfig.parsearLimites('-38.9, -72.8, -38.6, -72.4');
      expect(b.south, -38.9);
      expect(b.west, -72.8);
      expect(b.north, -38.6);
      expect(b.east, -72.4);
    });

    test(
      'un texto inválido o con extremos invertidos usa los de por defecto',
      () {
        final porDefecto = MapaConfig.limites;
        for (final texto in <String>[
          '',
          'a,b,c,d',
          '1,2,3',
          '-38.6,-72.4,-38.9,-72.8',
        ]) {
          final b = MapaConfig.parsearLimites(texto);
          expect(b.south, porDefecto.south, reason: texto);
          expect(b.east, porDefecto.east, reason: texto);
        }
      },
    );

    test('los límites por defecto cubren Temuco, Padre Las Casas, Labranza y la planta', () {
      final b = MapaConfig.limites;
      for (final p in <LatLng>[
        const LatLng(-38.7359, -72.5904), // centro de Temuco
        const LatLng(-38.7745, -72.6080), // Padre Las Casas
        const LatLng(-38.7655, -72.5865), // planta
        const LatLng(-38.7650, -72.8064), // punto más al oeste de Labranza
      ]) {
        expect(b.contains(p), isTrue, reason: '$p');
      }
      // El país entero queda fuera.
      expect(b.contains(const LatLng(-33.45, -70.66)), isFalse);
      expect(MapaConfig.zoomMinimo, greaterThanOrEqualTo(10));
    });
  });

  testWidgets('EcoMap restringe la cámara al área configurada', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mapTileProviderProvider.overrideWithValue(_SinRed())],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: EcoMap(marcadores: <MapaMarcador>[])),
        ),
      ),
    );

    final mapa = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(mapa.options.minZoom, MapaConfig.zoomMinimo);
    expect(mapa.options.cameraConstraint, isA<ContainCameraCenter>());
    final capa = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(capa.urlTemplate, MapaConfig.tilesUrl);
    expect(find.text(MapaConfig.atribucion), findsOneWidget);
  });
}
