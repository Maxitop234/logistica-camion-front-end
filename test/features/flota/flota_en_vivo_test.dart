import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/widgets/eco_chofer_avatar.dart';
import 'package:logistica_camion_front_end/core/config/mapa_config.dart';
import 'package:logistica_camion_front_end/core/format/zona_horaria.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/admin_harness.dart';

const Size _alto = Size(1200, 2400);

List<Map<String, Object?>> _flotaBase() => <Map<String, Object?>>[
  <String, Object?>{
    'id': 1,
    'patente': 'KJTR-21',
    'marca': 'Hino',
    'modelo': '500',
    'estado_operativo': 'en_ruta',
    'en_ruta': true,
    'chofer': <String, Object?>{
      'id': 7,
      'nombre': 'Pedro Soto',
      'avatar': <String, Object?>{
        'peinado': 'corto',
        'color_pelo': 'castano',
        'tono_piel': 'medio_claro',
        'lentes': true,
      },
    },
    'posicion': <String, Object?>{'latitud': -38.738, 'longitud': -72.592},
    'velocidad_kmh': 28.0,
    'ultima_actualizacion_gps': '2026-11-21T10:00:00Z',
    'antiguedad_segundos': 8,
    'estado_senal': 'en_linea',
    'ruta_activa': <String, Object?>{
      'id': 10,
      'estado': 'en_curso',
      'paradas_atendidas': 2,
      'paradas_totales': 5,
      'distancia_estimada_km': 6.4,
      'distancia_real_km': 2.3,
    },
  },
  <String, Object?>{
    'id': 2,
    'patente': 'GGTS-90',
    'marca': 'Isuzu',
    'modelo': 'NPR',
    'estado_operativo': 'disponible',
    'en_ruta': false,
    'chofer': null,
    'posicion': <String, Object?>{'latitud': -38.7655, 'longitud': -72.5865},
    'velocidad_kmh': 0.0,
    'ultima_actualizacion_gps': '2026-11-21T09:15:00Z',
    'antiguedad_segundos': 120,
    'estado_senal': 'atrasada',
    'ruta_activa': null,
  },
];

List<Map<String, Object?>> _puntosBase() => <Map<String, Object?>>[
  <String, Object?>{
    'id': 1,
    'nombre': 'Condominio Los Robles',
    'direccion': 'Av. Alemania 1050',
    'tipo_punto': 'condominio',
    'latitud': -38.7365,
    'longitud': -72.602,
    'porcentaje_llenado': 93,
    'estado_llenado': 'lleno',
    'origen_actualizacion': 'sensor_iot',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': true,
    'sensor_codigo': 'ESP32-ROBLES',
    'bateria_voltaje': 3.88,
    'activo': true,
    'lecturas': <Object?>[],
  },
  <String, Object?>{
    'id': 2,
    'nombre': 'Punto Reciclaje Plaza Aníbal Pinto',
    'direccion': 'Prat con Claro Solar',
    'tipo_punto': 'calle',
    'latitud': -38.7397,
    'longitud': -72.5901,
    'porcentaje_llenado': 80,
    'estado_llenado': 'alto',
    'origen_actualizacion': 'manual',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': false,
    'activo': true,
    'lecturas': <Object?>[],
  },
  <String, Object?>{
    'id': 3,
    'nombre': 'Condominio Parque Estadio',
    'direccion': 'Av. Pablo Neruda 01800',
    'tipo_punto': 'condominio',
    'latitud': -38.7421,
    'longitud': -72.615,
    'porcentaje_llenado': 35,
    'estado_llenado': 'bajo',
    'origen_actualizacion': 'manual',
    'altura_contenedor_cm': 120.0,
    'tiene_sensor': false,
    'activo': true,
    'lecturas': <Object?>[],
  },
];

http.Response _handlerMapa(String metodo, String ruta) {
  if (ruta == '/gps/flota') {
    return jsonResponse(<String, Object?>{'data': _flotaBase()});
  }
  if (ruta == '/rutas/10/traza') {
    return jsonResponse(<String, Object?>{
      'data': <String, Object?>{
        'ruta_id': 10,
        'estado': 'en_curso',
        'camion': <String, Object?>{'id': 1, 'patente': 'KJTR-21'},
        'chofer': <String, Object?>{'id': 7, 'nombre': 'Pedro Soto'},
        'distancia_estimada_km': 6.4,
        'distancia_real_km': 2.3,
        'encoded_polyline': null,
        'puntos': <Object?>[
          <String, Object?>{
            'latitud': -38.7655,
            'longitud': -72.5865,
            'velocidad_kmh': 22.0,
            'precision_m': 8.0,
            'capturado_en': '2026-11-21T09:50:00Z',
          },
          <String, Object?>{
            'latitud': -38.738,
            'longitud': -72.592,
            'velocidad_kmh': 28.0,
            'precision_m': 9.0,
            'capturado_en': '2026-11-21T10:00:00Z',
          },
        ],
      },
    });
  }
  if (ruta == '/puntos') {
    return jsonResponse(<String, Object?>{'data': _puntosBase()});
  }
  return jsonResponse(<String, Object?>{});
}

Future<void> _abrirMapa(
  WidgetTester tester, {
  Map<String, Object> prefs = const <String, Object>{},
  http.Response Function(String metodo, String ruta)? handler,
  Duration? polling,
}) => pumpAdminSection(
  tester,
  'Mapa',
  handler ?? _handlerMapa,
  size: _alto,
  prefs: prefs,
  intervaloPollingFlota: polling,
);

void main() {
  testWidgets('el mapa de flota muestra camiones y puntos reales de la API', (
    tester,
  ) async {
    await _abrirMapa(tester);

    expect(find.text('En ruta: 1 / 2'), findsOneWidget);
    expect(find.text('Listos para recolectar: 2 / 3'), findsOneWidget);
    expect(find.text('Camiones (2)'), findsOneWidget);
    expect(find.text('Contenedores (3)'), findsOneWidget);
    expect(find.text('Nuevo punto'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);
    expect(find.text('En línea'), findsOneWidget);
    expect(find.text('Señal atrasada'), findsOneWidget);
    expect(find.text('Lleno · 93 %'), findsNothing);
  });

  testWidgets('el interruptor cambia la lista y lo recuerda', (tester) async {
    await _abrirMapa(tester);

    await tester.tap(find.text('Contenedores (3)'));
    await tester.pumpAndSettle();

    expect(find.text('Lleno · 93 %'), findsOneWidget);
    expect(find.text('IoT · ESP32-ROBLES'), findsOneWidget);
    expect(find.text('KJTR-21 · Pedro Soto'), findsNothing);
    // El mapa muestra camiones y puntos reales (2 + 3 marcadores).
    expect(tester.widget<EcoMap>(find.byType(EcoMap)).marcadores, hasLength(5));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.byTooltip('Acercar mapa'), findsOneWidget);
    expect(find.byTooltip('Alejar mapa'), findsOneWidget);
    expect(find.byTooltip('Centrar mapa'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('mapa_lista'), 'contenedores');

    await tester.tap(find.text('Camiones (2)'));
    await tester.pumpAndSettle();
    expect(find.text('KJTR-21 · Pedro Soto'), findsOneWidget);
    expect(prefs.getString('mapa_lista'), 'camiones');
  });

  testWidgets(
    'tocar un camión abre su detalle con avatar y permite superponer la traza real',
    (tester) async {
      await _abrirMapa(tester);

      await tester.tap(find.text('KJTR-21 · Pedro Soto'));
      await tester.pumpAndSettle();

      expect(find.text('Camión KJTR-21'), findsOneWidget);
      expect(find.byType(EcoChoferAvatar), findsWidgets);
      expect(find.textContaining('2.3 km reales'), findsWidgets);
      expect(find.text('Ver traza real'), findsOneWidget);

      await tester.tap(find.text('Ver traza real'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Traza real de KJTR-21'), findsOneWidget);
      expect(
        tester.widget<EcoMap>(find.byType(EcoMap)).trazadoReal,
        hasLength(2),
      );

      await tester.tap(find.text('Ocultar traza'));
      await tester.pumpAndSettle();
      expect(tester.widget<EcoMap>(find.byType(EcoMap)).trazadoReal, isEmpty);
    },
  );

  testWidgets(
    'el botón Actualizar y el polling recargan flota y puntos reales',
    (tester) async {
      var llamadasFlota = 0;
      await _abrirMapa(
        tester,
        polling: const Duration(seconds: 12),
        handler: (String metodo, String ruta) {
          if (ruta == '/gps/flota') {
            llamadasFlota++;
            final lista = _flotaBase();
            if (llamadasFlota > 1) {
              lista.first['velocidad_kmh'] = 41.0;
            }
            return jsonResponse(<String, Object?>{'data': lista});
          }
          return _handlerMapa(metodo, ruta);
        },
      );

      expect(find.textContaining('28 km/h'), findsOneWidget);
      await tester.pump(const Duration(seconds: 12));
      await tester.pumpAndSettle();
      expect(find.textContaining('41 km/h'), findsOneWidget);
      expect(llamadasFlota, greaterThanOrEqualTo(2));
    },
  );

  testWidgets(
    'la rueda sobre el mapa hace zoom sin mover el scroll y fuera sí desplaza',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Mapa',
        _handlerMapa,
        size: const Size(1280, 800),
      );

      double zoomMapa() => tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera
          .zoom;

      ScrollPosition scrollPagina() => tester
          .state<ScrollableState>(
            find.ancestor(
              of: find.byType(EcoMap),
              matching: find.byType(Scrollable),
            ),
          )
          .position;

      await tester.ensureVisible(find.byType(EcoMap));
      await tester.pumpAndSettle();

      final zoomInicial = zoomMapa();
      final scrollInicial = scrollPagina().pixels;
      final puntoEnMapa =
          tester.getTopLeft(find.byType(EcoMap)) + const Offset(120, 60);
      final raton = TestPointer(1, PointerDeviceKind.mouse);

      await tester.sendEventToBinding(raton.hover(puntoEnMapa));
      await tester.sendEventToBinding(raton.scroll(const Offset(0, -100)));
      await tester.pump();
      final zoomAcercado = zoomMapa();
      expect(zoomAcercado, greaterThan(zoomInicial));
      expect(scrollPagina().pixels, scrollInicial);

      await tester.sendEventToBinding(raton.scroll(const Offset(0, 100)));
      await tester.pump();
      expect(zoomMapa(), lessThan(zoomAcercado));
      expect(scrollPagina().pixels, scrollInicial);

      for (var i = 0; i < 20; i++) {
        await tester.sendEventToBinding(raton.scroll(const Offset(0, -200)));
      }
      await tester.pump();
      expect(zoomMapa(), 18.0);
      expect(scrollPagina().pixels, scrollInicial);

      for (var i = 0; i < 20; i++) {
        await tester.sendEventToBinding(raton.scroll(const Offset(0, 200)));
      }
      await tester.pump();
      expect(zoomMapa(), MapaConfig.zoomMinimo);
      expect(scrollPagina().pixels, scrollInicial);

      await tester.ensureVisible(find.byTooltip('Acercar mapa'));
      await tester.tap(find.byTooltip('Acercar mapa'));
      await tester.pump();
      expect(zoomMapa(), MapaConfig.zoomMinimo + 1);
      await tester.ensureVisible(find.byTooltip('Centrar mapa'));
      await tester.tap(find.byTooltip('Centrar mapa'));
      await tester.pump();
      expect(zoomMapa(), closeTo(zoomInicial, 0.2));

      await tester.ensureVisible(find.text('Mapa GPS de Flota en Vivo'));
      await tester.pump();
      final scrollAntesFuera = scrollPagina().pixels;
      final fueraDelMapa = tester.getCenter(
        find.text('Mapa GPS de Flota en Vivo'),
      );
      await tester.sendEventToBinding(raton.hover(fueraDelMapa));
      await tester.sendEventToBinding(raton.scroll(const Offset(0, 200)));
      await tester.pump();
      expect(scrollPagina().pixels, greaterThan(scrollAntesFuera));
    },
  );
  testWidgets(
    'el mapa muestra por defecto los sectores de hoy y permite elegir otro',
    (tester) async {
      final hoy = hoyNegocio().weekday;
      final otroDia = hoy % 7 + 1;
      await _abrirMapa(
        tester,
        handler: (String metodo, String ruta) {
          if (ruta == '/sectores') {
            return jsonResponse(<String, Object?>{
              'data': <Object?>[
                <String, Object?>{
                  'id': 10,
                  'nombre': 'Las Quilas, centro',
                  'dias_recoleccion': <int>[hoy],
                  'activo': true,
                },
                <String, Object?>{
                  'id': 20,
                  'nombre': 'Labranza',
                  'dias_recoleccion': <int>[otroDia],
                  'activo': true,
                },
              ],
            });
          }
          if (ruta == '/puntos') {
            final puntos = _puntosBase();
            puntos[0]['sector_id'] = 10;
            puntos[1]['sector_id'] = 10;
            puntos[2]['sector_id'] = 20;
            return jsonResponse(<String, Object?>{'data': puntos});
          }
          return _handlerMapa(metodo, ruta);
        },
      );

      List<MapaMarcador> marcadores() =>
          tester.widget<EcoMap>(find.byType(EcoMap)).marcadores;

      // Hoy: 2 puntos de Las Quilas + 2 camiones.
      expect(find.textContaining('Recolección de hoy'), findsOneWidget);
      expect(marcadores(), hasLength(4));
      expect(find.text('Contenedores (2)'), findsOneWidget);

      await tester.tap(find.textContaining('Recolección de hoy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Labranza · 1 punto').last);
      await tester.pumpAndSettle();

      expect(marcadores(), hasLength(3));
      expect(find.text('Contenedores (1)'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('mapa_filtro_sector'), 'sector:20');

      await tester.tap(find.text('Labranza · 1 punto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Todos los sectores · 3 puntos').last);
      await tester.pumpAndSettle();

      expect(marcadores(), hasLength(5));
      expect(prefs.getString('mapa_filtro_sector'), 'todos');
    },
  );

  testWidgets('el contador sigue a los filtros y coincide con la lista', (
    tester,
  ) async {
    await _abrirMapa(
      tester,
      prefs: <String, Object>{'mapa_filtro_sector': 'todos'},
      handler: (String metodo, String ruta) {
        if (ruta == '/sectores') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[
              for (final (int id, String nombre) in <(int, String)>[
                (10, 'Centro'),
                (20, 'Labranza'),
              ])
                <String, Object?>{
                  'id': id,
                  'nombre': nombre,
                  'dias_recoleccion': <int>[1],
                  'activo': true,
                },
            ],
          });
        }
        if (ruta == '/puntos') {
          final puntos = _puntosBase();
          puntos[0]['sector_id'] = 10;
          puntos[1]['sector_id'] = 10;
          puntos[2]['sector_id'] = 20;
          return jsonResponse(<String, Object?>{'data': puntos});
        }
        return _handlerMapa(metodo, ruta);
      },
    );

    void esperar(int visibles, int total) {
      final sustantivo = total == 1 ? 'punto' : 'puntos';
      expect(
        find.text('Mostrando $visibles de $total $sustantivo'),
        findsOneWidget,
      );
      expect(find.text('Contenedores ($visibles)'), findsOneWidget);
    }

    esperar(3, 3);
    expect(find.text('Lleno 1'), findsOneWidget);
    expect(find.text('Alto 1'), findsOneWidget);
    expect(find.text('Bajo 1'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Lleno'));
    await tester.pumpAndSettle();
    esperar(1, 3);
    expect(find.text('Alto 1'), findsNothing);

    await tester.tap(find.textContaining('Todos los sectores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Labranza · 1 punto').last);
    await tester.pumpAndSettle();
    esperar(0, 1);

    await tester.tap(find.widgetWithText(FilterChip, 'Bajo'));
    await tester.pumpAndSettle();
    esperar(1, 1);
    expect(find.text('Bajo 1'), findsOneWidget);
  });

  testWidgets('el tipo de punto se combina con el sector y el nivel', (
    tester,
  ) async {
    await _abrirMapa(
      tester,
      prefs: <String, Object>{'mapa_filtro_sector': 'todos'},
      handler: (String metodo, String ruta) {
        if (ruta == '/sectores') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[
              for (final (int id, String nombre) in <(int, String)>[
                (10, 'Centro'),
                (20, 'Labranza'),
              ])
                <String, Object?>{
                  'id': id,
                  'nombre': nombre,
                  'dias_recoleccion': <int>[1],
                  'activo': true,
                },
            ],
          });
        }
        if (ruta == '/puntos') {
          final puntos = _puntosBase();
          puntos[0]['sector_id'] = 10;
          puntos[1]['sector_id'] = 10;
          puntos[2]['sector_id'] = 20;
          return jsonResponse(<String, Object?>{'data': puntos});
        }
        return _handlerMapa(metodo, ruta);
      },
    );

    List<MapaMarcador> marcadores() =>
        tester.widget<EcoMap>(find.byType(EcoMap)).marcadores;

    Future<void> elegir(String actual, String opcion) async {
      await tester.tap(find.text(actual));
      await tester.pumpAndSettle();
      await tester.tap(find.text(opcion).last);
      await tester.pumpAndSettle();
    }

    void esperar(int visibles, int total) {
      final sustantivo = total == 1 ? 'punto' : 'puntos';
      expect(
        find.text('Mostrando $visibles de $total $sustantivo'),
        findsOneWidget,
      );
      expect(find.text('Contenedores ($visibles)'), findsOneWidget);
      // Más los 2 camiones.
      expect(marcadores(), hasLength(visibles + 2));
      expect(find.text('Listos para recolectar: 2 / 3'), findsOneWidget);
    }

    esperar(3, 3);

    await elegir('Todos los tipos', 'Solo condominios');
    esperar(2, 2);
    expect(find.text('Lleno 1'), findsOneWidget);
    expect(find.text('Bajo 1'), findsOneWidget);
    expect(find.text('Alto 1'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Lleno'));
    await tester.pumpAndSettle();
    esperar(1, 2);

    await elegir('Todos los sectores · 3 puntos', 'Labranza · 1 punto');
    expect(find.text('Mostrando 0 de 1 punto'), findsOneWidget);
    expect(find.text('Contenedores (0)'), findsOneWidget);
    expect(
      find.text('No hay condominios con este nivel en el sector elegido.'),
      findsOneWidget,
    );

    await elegir('Solo condominios', 'Todos los tipos');
    await tester.tap(find.widgetWithText(FilterChip, 'Todos'));
    await tester.pumpAndSettle();
    await elegir('Labranza · 1 punto', 'Todos los sectores · 3 puntos');
    esperar(3, 3);
    expect(find.text('Alto 1'), findsOneWidget);
  });
}
