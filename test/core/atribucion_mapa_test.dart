import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/config/mapa_config.dart';
import 'package:logistica_camion_front_end/core/providers.dart';
import 'package:logistica_camion_front_end/features/desvios/presentation/mini_mapa_desvio.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/ruta_activa.dart';

void main() {
  testWidgets('el mini mapa de desvíos muestra la atribución de las teselas', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mapTileProviderProvider.overrideWithValue(null)],
        child: const MaterialApp(
          home: Scaffold(
            body: MiniMapaDesvio(
              planificada: <GeoPunto>[
                GeoPunto(-38.74, -72.60),
                GeoPunto(-38.74, -72.58),
              ],
              real: <GeoPunto>[
                GeoPunto(-38.739, -72.60),
                GeoPunto(-38.739, -72.58),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text(MapaConfig.atribucion), findsOneWidget);
  });
}
