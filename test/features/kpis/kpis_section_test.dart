import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logistica_camion_front_end/core/export/guardar_archivo.dart';
import 'package:logistica_camion_front_end/features/kpis/data/kpis_ejemplo.dart';
import 'package:logistica_camion_front_end/features/kpis/data/kpis_repository.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/kpi_dashboard.dart';

import '../../support/admin_harness.dart';

const Size _alto = Size(1200, 4200);

Map<String, Object?> _dashboardJson() => <String, Object?>{
  'data': <String, Object?>{
    'kpi_01': <String, Object?>{
      'promedio_min': '142.50',
      'linea_base_min': 160,
      'por_chofer': <Object?>[
        <String, Object?>{
          'id': 1,
          'nombre': 'Pedro Soto',
          'rutas': 10,
          'promedio_min': 130,
        },
      ],
      'por_camion': <Object?>[
        <String, Object?>{
          'id': 1,
          'patente': 'AA1111',
          'rutas': 10,
          'promedio_min': 135,
        },
      ],
    },
    'kpi_02': <String, Object?>{
      'promedio_min': 11.4,
      'umbral_anomalo_min': 25,
      'tramos_anomalos': <Object?>[
        <String, Object?>{
          'ruta_id': 9,
          'desde': 'Feria Pinto',
          'hasta': 'UFRO',
          'minutos': 38,
        },
      ],
    },
    'kpi_03': <String, Object?>{
      'total': 412,
      'total_periodo_anterior': 400,
      'series': <Object?>[
        <String, Object?>{
          'periodo': '2026-10',
          'etiqueta': 'oct 2026',
          'puntos': 200,
        },
        <String, Object?>{
          'periodo': '2026-11',
          'etiqueta': 'nov 2026',
          'puntos': 212,
        },
      ],
    },
    'kpi_04': <String, Object?>{
      // Desordenado: la app lo ordena de mayor a menor.
      'choferes': <Object?>[
        <String, Object?>{'id': 2, 'nombre': 'Camila Rojas', 'puntos': 90},
        <String, Object?>{'id': 1, 'nombre': 'Pedro Soto', 'puntos': 150},
      ],
      'camiones': <Object?>[
        <String, Object?>{'id': 1, 'patente': 'AA1111', 'puntos': 240},
      ],
    },
    'kpi_05': <String, Object?>{
      'desviacion_promedio_min': -3.5,
      'rango_aceptable_min': 10,
      'por_ruta': <Object?>[
        <String, Object?>{
          'ruta_id': 9,
          'fecha': '2026-11-18',
          'desviacion_min': -3.5,
        },
      ],
    },
    'kpi_06': <String, Object?>{
      'porcentaje': 58.3,
      'puntos_excluidos': 700,
      'puntos_evaluados': 1200,
      'series': <Object?>[
        <String, Object?>{
          'periodo': '2026-11',
          'etiqueta': 'nov 2026',
          'porcentaje': 58.3,
        },
      ],
    },
  },
};

/// Alertas del backend: una por grupo, una de tipo desconocido (se ignora)
/// y desordenadas por prioridad.
Map<String, Object?> _alertasJson() => <String, Object?>{
  'data': <Object?>[
    <String, Object?>{
      'id': 'eta-1',
      'tipo': 'desviacion_eta',
      'severidad': 'baja',
      'titulo': 'Llegadas antes en Padre Las Casas',
      'detalle': 'La ruta #95 llegó 4 min antes.',
      'recomendacion': 'Restar 4 min a las horas estimadas.',
      'kpi': 'KPI-05',
    },
    <String, Object?>{
      'id': 'desborde-12',
      'tipo': 'desborde',
      'severidad': 'alta',
      'titulo': 'Feria Pinto estuvo 26 h lleno',
      'detalle': 'Superó el límite de 12 h.',
      'recomendacion': 'Priorizarlo en la próxima ruta.',
    },
    <String, Object?>{
      'id': 'sensor-7',
      'tipo': 'sensor_sin_reporte',
      'severidad': 'media',
      'titulo': 'Sensor de Pueblo Nuevo sin reportar',
      'detalle': 'Sin lecturas hace 5 h.',
      'recomendacion': 'Revisar el dispositivo en terreno.',
    },
    <String, Object?>{
      'id': 'x',
      'tipo': 'tipo_futuro',
      'severidad': 'alta',
      'titulo': 'Tipo desconocido',
    },
  ],
};

/// Respuesta del backend según la ruta. Por defecto sin alertas, para no
/// mezclar sus etiquetas con las de las tarjetas KPI.
http.Response _respuesta(String ruta, {bool conAlertas = false}) {
  if (ruta.startsWith('/kpis/alertas')) {
    return jsonResponse(
      conAlertas ? _alertasJson() : <String, Object?>{'data': <Object?>[]},
    );
  }
  return jsonResponse(_dashboardJson());
}

/// Guarda lo que la app intentó descargar.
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
  testWidgets('muestra los seis KPI con los datos del backend', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta),
      size: _alto,
    );

    final consulta = log.lines.singleWhere(
      (String l) => l.startsWith('GET /kpis/dashboard'),
    );
    expect(consulta, contains('agrupacion=mes'));
    expect(consulta, contains('fecha_inicio='));

    for (final codigo in <String>[
      'KPI-01',
      'KPI-02',
      'KPI-03',
      'KPI-04',
      'KPI-05',
      'KPI-06',
    ]) {
      expect(find.text(codigo), findsOneWidget);
    }
    // KPI-01: 142,5 min → 2 h 23 min, 11 % bajo la línea base.
    expect(find.text('2 h 23 min'), findsOneWidget);
    expect(find.text('-11 % respecto a la línea base'), findsOneWidget);
    // KPI-02: tramo anómalo.
    expect(find.text('1 tramo(s) sobre 25 min'), findsOneWidget);
    expect(find.textContaining('De Feria Pinto a UFRO'), findsOneWidget);
    // KPI-03: total y variación.
    expect(find.text('412'), findsOneWidget);
    expect(find.text('+3 % vs periodo anterior'), findsOneWidget);
    expect(find.text('nov 2026'), findsNWidgets(2));
    // KPI-04: ordenado de mayor a menor.
    expect(find.text('Chofer con más puntos atendidos (150)'), findsOneWidget);
    expect(find.text('Mayor'), findsOneWidget);
    expect(find.text('Menor'), findsOneWidget);
    // KPI-05: dentro del rango.
    expect(find.text('-3,5 min (antes)'), findsWidgets);
    expect(find.text('Dentro del rango (±10 min)'), findsOneWidget);
    // KPI-06.
    expect(find.text('58,3 %'), findsOneWidget);
    expect(find.text('700 de 1200 puntos evaluados'), findsOneWidget);
  });

  testWidgets('cambiar la agrupación vuelve a consultar', (tester) async {
    final log = await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta),
      size: _alto,
    );
    await tester.tap(
      find.ancestor(of: find.text('Mes'), matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Semana').last);
    await tester.pumpAndSettle();

    expect(log.lines.last, contains('agrupacion=semana'));
  });

  testWidgets('exporta el reporte que entrega el backend', (tester) async {
    final descargas = _Descargas();
    final log = await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => ruta.startsWith('/kpis/exportar')
          ? http.Response.bytes(
              <int>[37, 80, 68, 70],
              200,
              headers: <String, String>{
                'content-type': 'application/pdf',
                'content-disposition': 'attachment; filename="reporte_kpi.pdf"',
              },
            )
          : _respuesta(ruta),
      size: _alto,
      overrides: [guardarArchivoProvider.overrideWithValue(descargas.guardar)],
    );

    await tester.tap(find.text('Exportar PDF'));
    await tester.pumpAndSettle();

    expect(log.lines.last, startsWith('GET /kpis/exportar?'));
    expect(log.lines.last, contains('formato=pdf'));
    expect(descargas.archivos.single.$1, 'reporte_kpi.pdf');
    expect(descargas.archivos.single.$2, <int>[37, 80, 68, 70]);
    expect(find.text('Guardado reporte_kpi.pdf'), findsOneWidget);
  });

  testWidgets('sin endpoint usa datos de ejemplo y arma el CSV en la app', (
    tester,
  ) async {
    final descargas = _Descargas();
    await pumpAdminSection(
      tester,
      'KPI',
      (_, _) => jsonResponse(<String, Object?>{'message': 'Not found'}, 404),
      size: _alto,
      overrides: [guardarArchivoProvider.overrideWithValue(descargas.guardar)],
    );

    // Datos de ejemplo, sin aviso.
    expect(find.text('KPI-06 · Excluidos'), findsOneWidget);
    expect(
      find.text('Porcentaje de puntos excluidos por estado "no listo"'),
      findsOneWidget,
    );

    // El PDF necesita el backend.
    await tester.tap(find.text('Exportar PDF'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('El backend aún no genera el PDF'),
      findsOneWidget,
    );
    expect(descargas.archivos, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Exportar CSV'));
    await tester.pumpAndSettle();
    final (nombre, bytes, tipo) = descargas.archivos.single;
    expect(nombre, endsWith('.csv'));
    expect(tipo, 'text/csv');
    expect(utf8.decode(bytes), contains('KPI-06;Puntos excluidos (%)'));
    expect(find.textContaining('generado en la app'), findsOneWidget);
  });

  testWidgets('el selector oculta y muestra indicadores y lo recuerda', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta),
      size: _alto,
    );
    expect(find.text('Qué mostrar (6 de 6 indicadores)'), findsOneWidget);
    expect(find.text('Mostrar todo'), findsNothing);

    await tester.tap(find.text('KPI-03 · Puntos vaciados'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('KPI-05 · Desviación'));
    await tester.pumpAndSettle();

    expect(find.text('Qué mostrar (4 de 6 indicadores)'), findsOneWidget);
    // Las tarjetas ocultas desaparecen (el código solo queda en el selector).
    expect(find.text('KPI-03'), findsNothing);
    expect(find.text('KPI-05'), findsNothing);
    expect(find.text('KPI-04'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('kpis_visibles'), 'KPI-01,KPI-02,KPI-04,KPI-06');

    await tester.tap(find.text('Mostrar todo'));
    await tester.pumpAndSettle();
    expect(find.text('KPI-03'), findsOneWidget);
    expect(find.text('KPI-05'), findsOneWidget);
    expect(
      prefs.getString('kpis_visibles'),
      'KPI-01,KPI-02,KPI-03,KPI-04,KPI-05,KPI-06',
    );
  });

  testWidgets('respeta la selección guardada y avisa si no hay ninguno', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta),
      size: _alto,
      prefs: <String, Object>{'kpis_visibles': 'KPI-02'},
    );
    expect(find.text('KPI-02'), findsOneWidget);
    for (final codigo in <String>[
      'KPI-01',
      'KPI-03',
      'KPI-04',
      'KPI-05',
      'KPI-06',
    ]) {
      expect(find.text(codigo), findsNothing);
    }

    await tester.tap(find.text('KPI-02 · Tiempo entre puntos'));
    await tester.pumpAndSettle();
    expect(find.text('No hay indicadores seleccionados.'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Mostrar todos'));
    await tester.pumpAndSettle();
    expect(find.text('KPI-06'), findsOneWidget);
  });

  testWidgets('el panel agrupa las alertas por tema y prioridad', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta, conAlertas: true),
      size: _alto,
    );

    expect(
      log.lines.where((String l) => l.startsWith('GET /kpis/alertas?')),
      hasLength(1),
    );
    expect(find.text('Alertas y recomendaciones'), findsWidgets);
    expect(find.textContaining('Datos de ejemplo'), findsNothing);
    // Resumen por prioridad.
    expect(find.text('1 · Prioridad alta'), findsOneWidget);
    expect(find.text('1 · Prioridad media'), findsOneWidget);
    expect(find.text('1 · Informativa'), findsOneWidget);
    // Un grupo por tema; el tipo desconocido no aparece.
    expect(find.text('Horas estimadas'), findsOneWidget);
    expect(find.text('Paradas omitidas y desbordes'), findsOneWidget);
    expect(find.text('Salud de sensores'), findsOneWidget);
    expect(find.text('Tipo desconocido'), findsNothing);
    expect(
      find.text('Restar 4 min a las horas estimadas.', findRichText: true),
      findsNothing,
    );
    expect(
      find.textContaining(
        'Restar 4 min a las horas estimadas.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  testWidgets('marcar como revisada oculta la alerta y se puede restaurar', (
    tester,
  ) async {
    await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta, conAlertas: true),
      size: _alto,
    );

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

    expect(find.text('Feria Pinto estuvo 26 h lleno'), findsNothing);
    expect(find.text('Paradas omitidas y desbordes'), findsNothing);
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
    expect(find.text('Paradas omitidas y desbordes'), findsOneWidget);
    expect(prefs.getStringList('kpi_alertas_revisadas'), isEmpty);
  });

  testWidgets('el panel se oculta con su interruptor y no consulta alertas', (
    tester,
  ) async {
    final log = await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => _respuesta(ruta, conAlertas: true),
      size: _alto,
      prefs: <String, Object>{'kpi_alertas_visible': false},
    );

    expect(find.text('Salud de sensores'), findsNothing);
    expect(
      log.lines.where((String l) => l.startsWith('GET /kpis/alertas')),
      isEmpty,
    );

    // "Mostrar todo" también vuelve a mostrar el panel.
    await tester.tap(find.text('Mostrar todo'));
    await tester.pumpAndSettle();
    expect(find.text('Salud de sensores'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(FilterChip, 'Alertas y recomendaciones'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Salud de sensores'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('kpi_alertas_visible'), isFalse);
  });

  testWidgets('sin endpoint de alertas muestra las de ejemplo', (tester) async {
    await pumpAdminSection(
      tester,
      'KPI',
      (_, ruta) => ruta.startsWith('/kpis/alertas')
          ? jsonResponse(<String, Object?>{'message': 'Not found'}, 404)
          : _respuesta(ruta),
      size: _alto,
    );

    expect(find.textContaining('Datos de ejemplo'), findsNothing);
    expect(find.text('3 paradas omitidas en la ruta #91'), findsOneWidget);
    expect(find.text('3 · Prioridad alta'), findsOneWidget);
  });

  test('el CSV usa ; con BOM y escapa los campos', () {
    final filtro = FiltroKpi(
      fechaInicio: DateTime(2026, 9),
      fechaFin: DateTime(2026, 11, 18),
      agrupacion: Agrupacion.mes,
    );
    final csv = kpiCsv(kpiDashboardEjemplo(filtro), filtro);
    expect(csv, startsWith('﻿Reporte de indicadores'));
    expect(csv, contains('Periodo;2026-09-01;2026-11-18;Mes'));
    expect(csv, contains('KPI-01;Tiempo promedio de ruta (min);142,0'));
    expect(csv, contains('KPI-03;sep 2026;'));
  });

  test('los periodos de ejemplo siguen la agrupación', () {
    expect(
      periodosEntre(
        DateTime(2026, 9, 15),
        DateTime(2026, 11, 18),
        Agrupacion.mes,
      ),
      <String>['sep 2026', 'oct 2026', 'nov 2026'],
    );
    expect(
      periodosEntre(
        DateTime(2026, 2),
        DateTime(2026, 11),
        Agrupacion.trimestre,
      ),
      <String>['T1 2026', 'T2 2026', 'T3 2026', 'T4 2026'],
    );
    expect(
      periodosEntre(DateTime(2025, 6), DateTime(2026, 1), Agrupacion.anio),
      <String>['2025', '2026'],
    );
  });
}
