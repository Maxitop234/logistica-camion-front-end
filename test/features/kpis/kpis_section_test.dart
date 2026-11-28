import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logistica_camion_front_end/core/export/guardar_archivo.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_card.dart';
import 'package:logistica_camion_front_end/core/widgets/eco_charts.dart';
import 'package:logistica_camion_front_end/features/kpis/presentation/kpi_card.dart';

import '../../support/admin_harness.dart';

const Size _alto = Size(1280, 6200);

Map<String, Object?> _kpiConDatos({
  required String id,
  required String categoria,
  required String titulo,
  required double valor,
  required String unidad,
  required String valorFormateado,
  required String meta,
  required double metaNumerica,
  String semaforo = 'cumple',
  bool esProyeccion = false,
  double? tendenciaPct = -4.5,
  bool? tendenciaPositiva = true,
  String interpretacion = 'Indicador dentro del objetivo operacional.',
  String comoSeCalcula = 'Cálculo de negocio validado en backend.',
  List<String> vistas = const <String>['linea', 'barras', 'tabla'],
  List<Map<String, Object?>>? seriesLinea,
  List<Map<String, Object?>>? comparacionBarras,
  Map<String, Object?>? tabla,
  List<Map<String, Object?>>? metricasUsadas,
}) => <String, Object?>{
  'id': id,
  'categoria': categoria,
  'titulo': titulo,
  'es_proyeccion': esProyeccion,
  'sin_datos_suficientes': false,
  'mensaje_sin_datos': 'Aún no hay datos suficientes para este período',
  'valor': valor,
  'unidad': unidad,
  'valor_formateado': valorFormateado,
  'meta': meta,
  'meta_numerica': metaNumerica,
  'semaforo': semaforo,
  'tendencia_pct': tendenciaPct,
  'tendencia_positiva': tendenciaPositiva,
  'interpretacion': interpretacion,
  'como_se_calcula': comoSeCalcula,
  'vistas_disponibles': vistas,
  'series_linea':
      seriesLinea ??
      <Map<String, Object?>>[
        <String, Object?>{'etiqueta': 'oct 2026', 'valor': valor + 10},
        <String, Object?>{'etiqueta': 'nov 2026', 'valor': valor},
      ],
  'comparacion_barras':
      comparacionBarras ??
      <Map<String, Object?>>[
        <String, Object?>{
          'etiqueta': 'AA1111',
          'valor': valor,
          'unidad': unidad,
          'detalle': '12 puntos',
        },
      ],
  'tabla':
      tabla ??
      <String, Object?>{
        'columnas': <String>['Elemento', 'Valor'],
        'filas': <List<String>>[
          <String>['AA1111', valorFormateado],
        ],
      },
  'metricas_usadas':
      metricasUsadas ??
      <Map<String, Object?>>[
        <String, Object?>{
          'nombre': 'Precio del diésel',
          'valor': r'$1.100 / L',
          'valor_numerico': 1100,
          'unidad': r'$/L',
          'es_referencia': true,
          'serie': <Object?>[],
        },
      ],
};

Map<String, Object?> _kpiSinDatos({
  required String id,
  required String categoria,
  required String titulo,
  required String meta,
}) => <String, Object?>{
  'id': id,
  'categoria': categoria,
  'titulo': titulo,
  'es_proyeccion': false,
  'sin_datos_suficientes': true,
  'mensaje_sin_datos': 'Aún no hay datos suficientes para este período',
  'valor': null,
  'unidad': '%',
  'valor_formateado': null,
  'meta': meta,
  'meta_numerica': null,
  'semaforo': 'sin_datos',
  'tendencia_pct': null,
  'tendencia_positiva': null,
  'interpretacion': 'Aún no hay datos suficientes para este período',
  'como_se_calcula': 'Requiere registros reales en el período.',
  'vistas_disponibles': <String>[],
  'series_linea': <Object?>[],
  'comparacion_barras': <Object?>[],
  'tabla': <String, Object?>{'columnas': <String>[], 'filas': <Object?>[]},
  'metricas_usadas': <Object?>[],
};

Map<String, Object?> _dashboardJson({
  bool conReferencia = true,
}) => <String, Object?>{
  'data': <String, Object?>{
    'periodo': <String, Object?>{
      'fecha_inicio': '2026-11-01',
      'fecha_fin': '2026-11-21',
      'agrupacion': 'semana',
    },
    'tiene_valores_referencia': conReferencia,
    'parametros': <Object?>[
      <String, Object?>{
        'clave': 'precio_combustible_litro',
        'etiqueta': 'Precio del diésel',
        'descripcion': 'Valor por litro usado para calcular combustible.',
        'valor': 1100,
        'unidad': r'$/L',
        'es_referencia': conReferencia,
        'min': 100,
        'max': 5000,
      },
      <String, Object?>{
        'clave': 'limite_velocidad_kmh',
        'etiqueta': 'Límite urbano de velocidad',
        'descripcion': 'Referencia legal urbana de Chile (50 km/h).',
        'valor': 50,
        'unidad': 'km/h',
        'es_referencia': false,
        'min': 20,
        'max': 120,
      },
    ],
    'kpis': <Object?>[
      _kpiConDatos(
        id: 'KPI-01',
        categoria: 'costos',
        titulo: 'Costo operativo por punto vaciado',
        valor: 4250,
        unidad: r'$/punto',
        valorFormateado: r'$4.250',
        meta: r'≤ $5.000/punto',
        metaNumerica: 5000,
        interpretacion: 'Costo por punto dentro de meta económica.',
        comoSeCalcula:
            '(Combustible + Arriendo total de flota) ÷ Puntos vaciados.',
        comparacionBarras: <Map<String, Object?>>[
          <String, Object?>{
            'etiqueta': 'KJTR-21',
            'valor': 4250,
            'unidad': r'$/punto',
            'detalle': '18 puntos',
          },
        ],
        tabla: <String, Object?>{
          'columnas': <String>['Camión', 'Costo/punto'],
          'filas': <List<String>>[
            <String>['KJTR-21', r'$4.250'],
          ],
        },
      ),
      _kpiConDatos(
        id: 'KPI-02',
        categoria: 'costos',
        titulo: 'Gasto en viajes evitables',
        valor: 12000,
        unidad: r'$',
        valorFormateado: r'$12.000',
        meta: r'$0 en viajes evitables',
        metaNumerica: 0,
        semaforo: 'no_cumple',
        vistas: const <String>['linea'],
      ),
      _kpiConDatos(
        id: 'KPI-03',
        categoria: 'costos',
        titulo: 'Uso de la flota arrendada',
        valor: 78.5,
        unidad: '%',
        valorFormateado: '78,5 %',
        meta: '≥ 80 % de uso',
        metaNumerica: 80,
        semaforo: 'cerca',
        vistas: const <String>['barras'],
      ),
      // Solo 1 período en series_linea para probar el aviso de < 2 períodos.
      _kpiConDatos(
        id: 'KPI-04',
        categoria: 'nivel_servicio',
        titulo: 'Recolección en el momento justo',
        valor: 86.0,
        unidad: '%',
        valorFormateado: '86,0 %',
        meta: '≥ 80 % entre 70 % y 90 %',
        metaNumerica: 80,
        vistas: const <String>['linea'],
        seriesLinea: <Map<String, Object?>>[
          <String, Object?>{'etiqueta': 'nov 2026', 'valor': 86.0},
        ],
      ),
      _kpiConDatos(
        id: 'KPI-05',
        categoria: 'nivel_servicio',
        titulo: 'Puntos atendidos antes del desborde',
        valor: 94.0,
        unidad: '%',
        valorFormateado: '94,0 %',
        meta: '≥ 95 % bajo 12 h llenos',
        metaNumerica: 95,
        semaforo: 'cerca',
        vistas: const <String>['tabla'],
      ),
      _kpiConDatos(
        id: 'KPI-06',
        categoria: 'operacion',
        titulo: 'Aprovechamiento de la ruta',
        valor: 1.8,
        unidad: 'km/punto',
        valorFormateado: '1,8 km/punto',
        meta: '≤ 2,5 km por punto',
        metaNumerica: 2.5,
        vistas: const <String>['linea'],
      ),
      _kpiConDatos(
        id: 'KPI-07',
        categoria: 'operacion',
        titulo: 'Cumplimiento del plan del día',
        valor: 96.5,
        unidad: '%',
        valorFormateado: '96,5 %',
        meta: '≥ 95 % paradas completadas',
        metaNumerica: 95,
        vistas: const <String>['linea'],
      ),
      _kpiConDatos(
        id: 'KPI-08',
        categoria: 'operacion',
        titulo: 'Sensores funcionando bien',
        valor: 0.0,
        unidad: '%',
        valorFormateado: '0,0 %',
        meta: '≥ 95 % con reporte reciente',
        metaNumerica: 95,
        semaforo: 'cerca',
        vistas: const <String>['barras', 'tabla'],
        comparacionBarras: <Map<String, Object?>>[
          <String, Object?>{
            'etiqueta': 'Centro',
            'valor': 0,
            'unidad': '%',
            'detalle': '0 de 8',
          },
          <String, Object?>{
            'etiqueta': 'Poniente',
            'valor': 0,
            'unidad': '%',
            'detalle': '0 de 8',
          },
        ],
        metricasUsadas: <Map<String, Object?>>[
          <String, Object?>{
            'nombre': 'Sensores confiables (< 8 h)',
            'valor': '0 de 16',
            'valor_numerico': 0,
            'unidad': 'puntos',
            'es_referencia': false,
            'serie': <Map<String, Object?>>[
              <String, Object?>{
                'etiqueta': 'Centro',
                'valor': 0,
                'unidad': '%',
              },
              <String, Object?>{
                'etiqueta': 'Poniente',
                'valor': 0,
                'unidad': '%',
              },
            ],
          },
        ],
      ),
      _kpiConDatos(
        id: 'KPI-09',
        categoria: 'operacion',
        titulo: 'Camiones necesarios mañana',
        valor: 2,
        unidad: 'camiones',
        valorFormateado: '2 camiones',
        meta: 'Error histórico ≤ 1 camión',
        metaNumerica: 2,
        esProyeccion: true,
        vistas: const <String>['tabla'],
      ),
      _kpiConDatos(
        id: 'KPI-10',
        categoria: 'choferes',
        titulo: 'Productividad por chofer',
        valor: 4.6,
        unidad: 'puntos/h',
        valorFormateado: '4,6 pts/h',
        meta: 'Sobre la mediana de su sector',
        metaNumerica: 4.0,
        vistas: const <String>['barras'],
      ),
      _kpiSinDatos(
        id: 'KPI-11',
        categoria: 'choferes',
        titulo: 'Conducción segura',
        meta: '≥ 95 % dentro de 50 km/h',
      ),
    ],
  },
};

Map<String, Object?> _alertasJson({bool incluirAlta = true}) =>
    <String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 'eta-1',
          'tipo': 'desviacion_eta',
          'severidad': 'baja',
          'titulo': 'Llegadas antes en Padre Las Casas',
          'detalle': 'La ruta #95 llegó 4 min antes.',
          'recomendacion': 'Restar 4 min a las horas estimadas.',
          'kpi': 'KPI-07',
        },
        if (incluirAlta)
          <String, Object?>{
            'id': 'desborde-12',
            'tipo': 'desborde',
            'severidad': 'alta',
            'titulo': 'Feria Pinto estuvo 26 h lleno',
            'detalle': 'Superó el límite de 12 h.',
            'recomendacion': 'Priorizarlo en la próxima ruta.',
            'kpi': 'KPI-05',
          },
        <String, Object?>{
          'id': 'sensor-7',
          'tipo': 'sensor_sin_reporte',
          'severidad': 'media',
          'titulo': 'Sensor de Pueblo Nuevo sin reportar',
          'detalle': 'Sin lecturas hace 9 h.',
          'recomendacion': 'Revisar el dispositivo en terreno.',
          'kpi': 'KPI-08',
        },
        <String, Object?>{
          'id': 'x',
          'tipo': 'tipo_futuro',
          'severidad': 'alta',
          'titulo': 'Tipo desconocido',
        },
      ],
    };

http.Response _respuesta(
  String metodo,
  String ruta, {
  bool conAlertas = false,
  bool incluirAlta = true,
  bool conReferencia = true,
}) {
  if (ruta.startsWith('/kpis/alertas')) {
    return jsonResponse(
      conAlertas
          ? _alertasJson(incluirAlta: incluirAlta)
          : <String, Object?>{'data': <Object?>[]},
    );
  }
  if (ruta.startsWith('/kpis/parametros') && metodo == 'PUT') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[],
      'message': 'Parámetros actualizados.',
    });
  }
  return jsonResponse(_dashboardJson(conReferencia: conReferencia));
}

class _Descargas {
  final List<(String, List<int>, String)> archivos =
      <(String, List<int>, String)>[];

  GuardarArchivo get guardar =>
      (String nombre, List<int> bytes, String tipo) async {
        archivos.add((nombre, bytes, tipo));
        return 'Guardado $nombre';
      };
}

void main() {
  testWidgets(
    'muestra encabezado actualizado, franja de estado, tarjetas compactas y despliega/oculta detalle con ancho completo',
    (tester) async {
      final log = await pumpAdminSection(
        tester,
        'Analítica',
        _respuesta,
        size: _alto,
      );

      final consulta = log.lines.singleWhere(
        (String l) => l.startsWith('GET /kpis/dashboard'),
      );
      expect(consulta, contains('agrupacion=semana'));

      // Encabezado actualizado sin KPI-01..06 ni tonelaje.
      expect(
        find.text(
          '12 indicadores de costos, nivel de servicio, operación y choferes.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('tonelaje'), findsNothing);
      expect(find.byType(FilterChip), findsNothing);

      // Franja de resumen general arriba (6 Cumple, 3 Cerca, 1 No cumple, 1 Sin datos).
      expect(find.text('Estado general (11 indicadores)'), findsOneWidget);
      expect(find.text('6 · Cumple'), findsOneWidget);
      expect(find.text('3 · Cerca'), findsOneWidget);
      expect(find.text('1 · No cumple'), findsOneWidget);
      expect(find.text('1 · Sin datos'), findsOneWidget);

      // Todos los 11 KPI visibles en estado compacto cerrado.
      for (var i = 1; i <= 11; i++) {
        expect(
          find.text('KPI-${i.toString().padLeft(2, '0')}'),
          findsOneWidget,
        );
      }
      expect(find.text('Ver detalle'), findsNWidgets(11));
      expect(find.text('Ocultar detalle'), findsNothing);
      // El detalle está oculto mientras las tarjetas están cerradas.
      expect(
        find.text('Costo por punto dentro de meta económica.'),
        findsNothing,
      );

      final kpi01Card = find.byKey(const ValueKey<String>('KPI-01'));
      final kpi02Card = find.byKey(const ValueKey<String>('KPI-02'));
      final anchoCerrada = tester.getSize(kpi01Card).width;

      // Pulsar «Ver detalle» en KPI-01 despliega su contenido y muestra
      // «Ocultar detalle» arriba (cabecera) y abajo (pie).
      await tester.tap(
        find.descendant(of: kpi01Card, matching: find.text('Ver detalle')),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: kpi01Card, matching: find.text('Ocultar detalle')),
        findsNWidgets(2),
      );
      final botonArriba = find.byKey(
        const ValueKey<String>('kpi-ocultar-arriba-KPI-01'),
      );
      final botonAbajo = find.byKey(
        const ValueKey<String>('kpi-toggle-abajo-KPI-01'),
      );
      expect(botonArriba, findsOneWidget);
      expect(botonAbajo, findsOneWidget);
      expect(tester.getSize(botonArriba).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(botonAbajo).height, greaterThanOrEqualTo(48));
      expect(
        tester.getTopLeft(botonArriba).dy,
        lessThan(tester.getTopLeft(botonAbajo).dy),
      );
      expect(
        find.text('Costo por punto dentro de meta económica.'),
        findsOneWidget,
      );
      expect(find.text('-4,5 % vs ant.'), findsOneWidget);
      expect(
        find.text('(Combustible + Arriendo total de flota) ÷ Puntos vaciados.'),
        findsOneWidget,
      );
      // En escritorio la tarjeta abierta ocupa todo el ancho (más que en grilla).
      expect(tester.getSize(kpi01Card).width, greaterThan(anchoCerrada * 2));

      // Cambio de vista y desplegable «Métricas usadas» cerrado por defecto.
      await tester.tap(find.text('Comparación'));
      await tester.pumpAndSettle();
      expect(find.text('KJTR-21'), findsOneWidget);

      await tester.tap(find.text('Detalle'));
      await tester.pumpAndSettle();
      expect(find.text('Costo/punto'), findsOneWidget);

      expect(find.text('Precio del diésel'), findsNothing);
      await tester.tap(find.text('Métricas usadas (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Precio del diésel'), findsOneWidget);
      expect(find.text('Valor de referencia'), findsOneWidget);

      // Permite mantener varias tarjetas abiertas a la vez (2 botones por tarjeta).
      await tester.tap(
        find.descendant(of: kpi02Card, matching: find.text('Ver detalle')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ocultar detalle'), findsNWidgets(4));

      // Cerrar KPI-01 desde el botón superior «Ocultar detalle» sin cerrar KPI-02.
      await tester.tap(botonArriba);
      await tester.pumpAndSettle();
      expect(find.text('Ocultar detalle'), findsNWidgets(2));
      expect(
        find.descendant(of: kpi01Card, matching: find.text('Ver detalle')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'recuadros de resumen y pestañas alineados en ancho y sin barras repetidas en Métricas usadas',
    (tester) async {
      await pumpAdminSection(tester, 'Analítica', _respuesta, size: _alto);

      // Anchos alineados entre alertas, período, estado general y pestañas.
      final tarjetaAlertas = find
          .ancestor(
            of: find.text('Alertas y recomendaciones (0)'),
            matching: find.byType(EcoCard),
          )
          .first;
      final tarjetaPeriodo = find
          .ancestor(
            of: find.text('Período y exportación'),
            matching: find.byType(EcoCard),
          )
          .first;
      final tarjetaResumen = find
          .ancestor(
            of: find.text('Estado general (11 indicadores)'),
            matching: find.byType(EcoCard),
          )
          .first;
      final tarjetaPestanas = find
          .ancestor(
            of: find.text('Desplegar todos'),
            matching: find.byType(EcoCard),
          )
          .first;

      final anchoBase = tester.getSize(tarjetaAlertas).width;
      expect(tester.getSize(tarjetaPeriodo).width, anchoBase);
      expect(tester.getSize(tarjetaResumen).width, anchoBase);
      expect(tester.getSize(tarjetaPestanas).width, anchoBase);

      // En KPI-08, «Métricas usadas → Sensores confiables (< 8 h)» muestra
      // su valor total ("0 de 16") sin repetir las barras de Comparación.
      final kpi08 = find.byKey(const ValueKey<String>('KPI-08'));
      await tester.tap(
        find.descendant(of: kpi08, matching: find.text('Ver detalle')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: kpi08, matching: find.byType(BarrasHorizontales)),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: kpi08, matching: find.text('Métricas usadas (1)')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sensores confiables (< 8 h)'), findsOneWidget);
      expect(find.text('0 de 16'), findsOneWidget);
      expect(
        find.descendant(of: kpi08, matching: find.byType(BarrasHorizontales)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'pestañas por categoría, control Desplegar/Contraer todos y aviso de < 2 períodos',
    (tester) async {
      await pumpAdminSection(tester, 'Analítica', _respuesta, size: _alto);

      // Filtrar por pestaña Nivel de servicio (KPI-04 con 1 período y KPI-05).
      await tester.tap(find.text('Nivel de servicio (2)'));
      await tester.pumpAndSettle();

      expect(find.byType(KpiBusinessCard), findsNWidgets(2));
      expect(find.text('KPI-01'), findsNothing);
      expect(find.text('KPI-04'), findsOneWidget);
      expect(find.text('KPI-05'), findsOneWidget);

      // Abrir KPI-04 muestra el aviso de al menos 2 períodos.
      final kpi04 = find.byKey(const ValueKey<String>('KPI-04'));
      await tester.tap(
        find.descendant(of: kpi04, matching: find.text('Ver detalle')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Se necesitan al menos 2 períodos para ver la tendencia'),
        findsOneWidget,
      );
      // Todavía queda KPI-05 cerrado → botón global sigue en «Desplegar todos».
      expect(find.text('Desplegar todos'), findsOneWidget);

      // Al abrir manualmente KPI-05 el botón cambia automáticamente a «Contraer todos».
      final kpi05 = find.byKey(const ValueKey<String>('KPI-05'));
      await tester.tap(
        find.descendant(of: kpi05, matching: find.text('Ver detalle')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Contraer todos'), findsOneWidget);

      // «Contraer todos» cierra todos los visibles y vuelve a «Desplegar todos».
      await tester.tap(find.text('Contraer todos'));
      await tester.pumpAndSettle();
      expect(find.text('Desplegar todos'), findsOneWidget);
      expect(find.text('Ocultar detalle'), findsNothing);

      // En pestaña Choferes, «Desplegar todos» muestra también estado sin datos de KPI-11.
      await tester.tap(find.text('Choferes (2)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desplegar todos'));
      await tester.pumpAndSettle();
      expect(find.text('Contraer todos'), findsOneWidget);
      expect(
        find.text('Aún no hay datos suficientes para este período'),
        findsOneWidget,
      );

      // Volver a Todos (11) incluye KPI cerrados → vuelve a «Desplegar todos».
      await tester.tap(find.text('Todos (11)'));
      await tester.pumpAndSettle();
      expect(find.text('Desplegar todos'), findsOneWidget);
      expect(find.byType(KpiBusinessCard), findsNWidgets(11));
    },
  );

  testWidgets('permite editar y guardar los parámetros generales de KPI', (
    tester,
  ) async {
    var conReferencia = true;
    final log = await pumpAdminSection(tester, 'Analítica', (metodo, ruta) {
      if (ruta.startsWith('/kpis/parametros') && metodo == 'PUT') {
        conReferencia = false;
      }
      return _respuesta(metodo, ruta, conReferencia: conReferencia);
    }, size: _alto);

    expect(
      find.textContaining('Algunos cálculos usan valores de referencia'),
      findsOneWidget,
    );

    await tester.tap(find.text('Parámetros generales'));
    await tester.pumpAndSettle();

    expect(find.text('Parámetros generales de KPI'), findsOneWidget);
    expect(find.text('Valor de referencia'), findsOneWidget);
    expect(find.text('Personalizado'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), '1250');
    await tester.tap(find.text('Guardar parámetros'));
    await tester.pumpAndSettle();

    expect(log.lines, contains('PUT /kpis/parametros'));
    expect(log.bodies.last, <String, Object?>{
      'precio_combustible_litro': 1250.0,
      'limite_velocidad_kmh': 50.0,
    });
    expect(
      find.textContaining('Algunos cálculos usan valores de referencia'),
      findsNothing,
    );
  });

  testWidgets('cambiar la agrupación vuelve a consultar', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'Analítica',
      _respuesta,
      size: _alto,
    );
    await tester.tap(
      find
          .ancestor(of: find.text('Por semana'), matching: find.byType(InkWell))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Por mes').last);
    await tester.pumpAndSettle();

    expect(log.lines.last, contains('agrupacion=mes'));
  });

  testWidgets('exporta reportes PDF y CSV entregados por el backend', (
    tester,
  ) async {
    final descargas = _Descargas();
    var exportCalls = 0;
    final log = await pumpAdminSection(
      tester,
      'Analítica',
      (metodo, ruta) {
        if (ruta.startsWith('/exportaciones')) {
          exportCalls++;
          if (exportCalls == 2) {
            return http.Response.bytes(
              'KPI;Valor\nKPI-01;4250\n'.codeUnits,
              200,
              headers: <String, String>{
                'content-type': 'text/csv',
                'content-disposition': 'attachment; filename="reporte_kpi.csv"',
              },
            );
          }
          return http.Response.bytes(
            '%PDF-1.4\n%%EOF'.codeUnits,
            200,
            headers: <String, String>{
              'content-type': 'application/pdf',
              'content-disposition': 'attachment; filename="reporte_kpi.pdf"',
            },
          );
        }
        return _respuesta(metodo, ruta);
      },
      size: _alto,
      overrides: [guardarArchivoProvider.overrideWithValue(descargas.guardar)],
    );

    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Período:'), findsOneWidget);
    await tester.tap(find.text('Descargar'));
    await tester.pumpAndSettle();
    expect(log.lines.last, startsWith('GET /exportaciones?'));
    expect(log.lines.last, contains('formato=pdf'));
    expect(log.lines.last, contains('conjuntos=kpis'));
    expect(descargas.archivos.first.$1, 'reporte_kpi.pdf');

    await tester.tap(find.text('Exportar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSV'));
    await tester.tap(find.text('Choferes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descargar'));
    await tester.pumpAndSettle();
    expect(log.lines.last, contains('formato=csv'));
    expect(log.lines.last, contains('conjuntos=kpis%2Cchoferes'));
    expect(descargas.archivos.last.$1, 'reporte_kpi.csv');
  });

  testWidgets(
    'alertas inicia cerrado aunque haya prioridad alta, muestra conteo y es plegable',
    (tester) async {
      final log = await pumpAdminSection(
        tester,
        'Analítica',
        (metodo, ruta) => _respuesta(metodo, ruta, conAlertas: true),
        size: _alto,
      );

      expect(
        log.lines.where((String l) => l.startsWith('GET /kpis/alertas?')),
        hasLength(1),
      );
      expect(find.text('Alertas y recomendaciones (3)'), findsOneWidget);
      expect(find.text('Salud de sensores'), findsNothing);

      // Desplegar muestra el listado.
      await tester.tap(find.byTooltip('Mostrar alertas'));
      await tester.pumpAndSettle();
      expect(find.text('1 · Prioridad alta'), findsOneWidget);
      expect(find.text('1 · Prioridad media'), findsOneWidget);
      expect(find.text('1 · Informativa'), findsOneWidget);
      expect(find.text('Horas estimadas'), findsOneWidget);
      expect(find.text('Paradas omitidas y desbordes'), findsOneWidget);
      expect(find.text('Salud de sensores'), findsOneWidget);
      expect(find.text('Tipo desconocido'), findsNothing);

      // Plegar alertas oculta el listado pero mantiene el título con conteo.
      await tester.tap(find.byTooltip('Ocultar alertas'));
      await tester.pumpAndSettle();
      expect(find.text('Alertas y recomendaciones (3)'), findsOneWidget);
      expect(find.text('Salud de sensores'), findsNothing);

      // Desplegar nuevamente.
      await tester.tap(find.byTooltip('Mostrar alertas'));
      await tester.pumpAndSettle();
      expect(find.text('Salud de sensores'), findsOneWidget);
    },
  );

  testWidgets(
    'alertas inicia cerrado cuando no hay alertas de prioridad alta',
    (tester) async {
      await pumpAdminSection(
        tester,
        'Analítica',
        (metodo, ruta) =>
            _respuesta(metodo, ruta, conAlertas: true, incluirAlta: false),
        size: _alto,
      );

      expect(find.text('Alertas y recomendaciones (2)'), findsOneWidget);
      // Inicia cerrado: el cuerpo no está visible hasta que el usuario lo abre.
      expect(find.text('Salud de sensores'), findsNothing);

      await tester.tap(find.byTooltip('Mostrar alertas'));
      await tester.pumpAndSettle();
      expect(find.text('Salud de sensores'), findsOneWidget);
      expect(find.text('Horas estimadas'), findsOneWidget);
    },
  );

  testWidgets('marcar como revisada oculta la alerta y se puede restaurar', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'Analítica',
      (metodo, ruta) => _respuesta(metodo, ruta, conAlertas: true),
      size: _alto,
    );
    await tester.tap(find.byTooltip('Mostrar alertas'));
    await tester.pumpAndSettle();

    final boton = find.descendant(
      of: find
          .ancestor(
            of: find.text('Feria Pinto estuvo 26 h lleno'),
            matching: find.byType(Row),
          )
          .first,
      matching: find.text('Marcar como revisada'),
    );
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Alertas y recomendaciones (2)'), findsOneWidget);
    expect(find.text('Feria Pinto estuvo 26 h lleno'), findsNothing);
    expect(find.text('1 revisada(s)'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('kpi_alertas_revisadas'), <String>[
      'desborde-12',
    ]);

    await tester.tap(find.text('Ver revisadas'));
    await tester.pumpAndSettle();
    expect(find.text('Feria Pinto estuvo 26 h lleno'), findsOneWidget);

    await tester.tap(find.text('Restaurar'));
    await tester.pumpAndSettle();
    expect(find.text('1 revisada(s)'), findsNothing);
    expect(find.text('Alertas y recomendaciones (3)'), findsOneWidget);
    expect(prefs.getStringList('kpi_alertas_revisadas'), isEmpty);
  });

  for (final (String nombre, Size tam) in <(String, Size)>[
    ('celular 360x780', const Size(360, 780)),
    ('escritorio 1280x800', const Size(1280, 800)),
  ]) {
    testWidgets('los 11 KPI abiertos no se cortan ni se superponen en $nombre', (
      tester,
    ) async {
      http.Response respuesta(String metodo, String ruta) {
        if (!ruta.startsWith('/kpis/dashboard')) {
          return _respuesta(metodo, ruta);
        }
        // KPI-09 con muchos puntos de % de acierto (unidad propia en la serie)
        // y etiquetas largas en el resto de las series.
        final json = _dashboardJson();
        final kpis =
            (json['data']! as Map<String, Object?>)['kpis']! as List<Object?>;
        for (final Object? k in kpis) {
          final m = k! as Map<String, Object?>;
          if (m['id'] == 'KPI-09') {
            m['vistas_disponibles'] = <String>['linea', 'tabla'];
            m['series_linea'] = <Object?>[
              for (var d = 1; d <= 14; d++)
                <String, Object?>{
                  'etiqueta': '${d.toString().padLeft(2, '0')}-11',
                  'valor': d.isEven ? 87.5 : 100,
                  'unidad': '%',
                },
            ];
          } else if ((m['series_linea']! as List<Object?>).isNotEmpty) {
            m['series_linea'] = <Object?>[
              for (var d = 1; d <= 9; d++)
                <String, Object?>{'etiqueta': 'sem $d', 'valor': 1234.5 * d},
            ];
          }
        }
        return jsonResponse(json);
      }

      await pumpAdminSection(tester, 'Analítica', respuesta);
      await tester.binding.setSurfaceSize(tam);
      await tester.pumpAndSettle();

      // Abre las 11 tarjetas.
      var guardia = 0;
      while (find.text('Ver detalle').evaluate().isNotEmpty && guardia++ < 20) {
        final b = find.text('Ver detalle').first;
        await tester.ensureVisible(b);
        await tester.tap(b);
        await tester.pumpAndSettle();
      }
      expect(find.text('Ver detalle'), findsNothing);

      // Recorre las tres vistas de cada tarjeta que las ofrece.
      for (final String vista in <String>[
        'Comparación',
        'Detalle',
        'Tendencia', // al final: deja visible el gráfico de líneas
      ]) {
        // Al pulsar una vista pasa a ser el botón activo (deja de ser
        // OutlinedButton), así que se pulsa siempre el primero que queda.
        final botones = find.widgetWithText(OutlinedButton, vista);
        var vueltas = 0;
        while (botones.evaluate().isNotEmpty && vueltas++ < 20) {
          await tester.ensureVisible(botones.first);
          await tester.tap(botones.first, warnIfMissed: false);
          await tester.pumpAndSettle();
        }
      }
      // KPI-09: unidad correcta en la tendencia (nunca "camiones" por punto).
      expect(find.text('87,5 %'), findsWidgets);
      expect(find.textContaining('87.5'), findsNothing);
      expect(find.textContaining('87,5 camiones'), findsNothing);
      // Ninguna etiqueta de los gráficos queda recortada por su límite de líneas.
      for (final Element e
          in find
              .descendant(
                of: find.byType(GraficoLinea),
                matching: find.byType(RichText),
              )
              .evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
      }
      expect(tester.takeException(), isNull);
    });
  }
}
