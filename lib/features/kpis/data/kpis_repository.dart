import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/kpi_dashboard.dart';
import 'kpis_ejemplo.dart';

/// Formatos del reporte exportable.
enum FormatoReporte {
  pdf('PDF', 'application/pdf'),
  csv('CSV', 'text/csv');

  const FormatoReporte(this.etiqueta, this.tipo);

  final String etiqueta;
  final String tipo;
}

/// Archivo listo para guardar.
class Reporte {
  const Reporte({
    required this.nombre,
    required this.bytes,
    required this.tipo,
    this.generadoLocalmente = false,
  });

  final String nombre;
  final List<int> bytes;
  final String tipo;

  /// `true` si el CSV se armó en la app porque el backend aún no exporta.
  final bool generadoLocalmente;
}

/// Indicadores de gestión (`/api/v1/kpis`).
class KpisRepository {
  const KpisRepository(this._api);

  final ApiClient _api;

  String _query(FiltroKpi f, [FormatoReporte? formato]) => Uri(
    queryParameters: <String, String>{
      'fecha_inicio': fechaApi(f.fechaInicio),
      'fecha_fin': fechaApi(f.fechaFin),
      'agrupacion': f.agrupacion.name,
      if (formato != null) 'formato': formato.name,
    },
  ).query;

  Future<ConOrigen<KpiDashboard>> dashboard(FiltroKpi filtro) async {
    try {
      final json = await _api.send('GET', '/kpis/dashboard?${_query(filtro)}');
      return ConOrigen<KpiDashboard>(
        KpiDashboard.fromJson(
          (json as Map<String, dynamic>)['data'] as Map<String, dynamic>,
        ),
      );
    } on ApiException catch (e) {
      if (!endpointNoImplementado(e)) {
        rethrow;
      }
      return ConOrigen<KpiDashboard>(
        kpiDashboardEjemplo(filtro),
        esEjemplo: true,
      );
    }
  }

  /// Descarga el reporte del backend. Si el backend aún no lo implementa, el
  /// CSV se arma en la app con [actual]; el PDF requiere el backend.
  Future<Reporte> exportar(
    FiltroKpi filtro,
    FormatoReporte formato,
    KpiDashboard actual,
  ) async {
    final nombre =
        'kpis_${fechaApi(filtro.fechaInicio)}_${fechaApi(filtro.fechaFin)}'
        '.${formato.name}';
    try {
      final archivo = await _api.download(
        '/kpis/exportar?${_query(filtro, formato)}',
      );
      return Reporte(
        nombre: archivo.nombre ?? nombre,
        bytes: archivo.bytes,
        tipo: archivo.tipo,
      );
    } on ApiException catch (e) {
      if (!endpointNoImplementado(e)) {
        rethrow;
      }
      if (formato == FormatoReporte.pdf) {
        throw const ApiException(
          'El backend aún no genera el PDF (GET /kpis/exportar). '
          'Mientras tanto puedes exportar en CSV.',
        );
      }
      return Reporte(
        nombre: nombre,
        bytes: utf8.encode(kpiCsv(actual, filtro)),
        tipo: FormatoReporte.csv.tipo,
        generadoLocalmente: true,
      );
    }
  }
}

/// CSV del tablero, separado por `;` y con BOM para que Excel en español
/// lo abra con acentos y columnas correctas.
String kpiCsv(KpiDashboard d, FiltroKpi f) {
  final filas = <List<Object>>[
    <Object>['Reporte de indicadores EcoRuta Temuco'],
    <Object>[
      'Periodo',
      fechaApi(f.fechaInicio),
      fechaApi(f.fechaFin),
      f.agrupacion.etiqueta,
    ],
    <Object>[],
    <Object>[
      'KPI-01',
      'Tiempo promedio de ruta (min)',
      decimal(d.kpi01.promedioMin),
    ],
    if (d.kpi01.lineaBaseMin != null)
      <Object>['KPI-01', 'Línea base (min)', decimal(d.kpi01.lineaBaseMin!)],
    for (final ItemKpi i in d.kpi01.porChofer)
      <Object>['KPI-01', 'Chofer: ${i.etiqueta}', decimal(i.valor)],
    for (final ItemKpi i in d.kpi01.porCamion)
      <Object>['KPI-01', 'Camión: ${i.etiqueta}', decimal(i.valor)],
    <Object>[
      'KPI-02',
      'Tiempo promedio entre puntos (min)',
      decimal(d.kpi02.promedioMin),
    ],
    for (final TramoAnomalo t in d.kpi02.tramosAnomalos)
      <Object>[
        'KPI-02',
        'Tramo anómalo ruta #${t.rutaId}: ${t.desde} a ${t.hasta}',
        decimal(t.minutos),
      ],
    <Object>['KPI-03', 'Puntos vaciados', d.kpi03.total],
    for (final ItemKpi i in d.kpi03.series)
      <Object>['KPI-03', i.etiqueta, i.valor.round()],
    for (final ItemKpi i in d.kpi04.choferes)
      <Object>['KPI-04', 'Chofer: ${i.etiqueta}', i.valor.round()],
    for (final ItemKpi i in d.kpi04.camiones)
      <Object>['KPI-04', 'Camión: ${i.etiqueta}', i.valor.round()],
    <Object>[
      'KPI-05',
      'Desviación promedio (min)',
      decimal(d.kpi05.desviacionPromedioMin),
    ],
    for (final ItemKpi i in d.kpi05.porRuta)
      <Object>['KPI-05', i.etiqueta, decimal(i.valor)],
    <Object>['KPI-06', 'Puntos excluidos (%)', decimal(d.kpi06.porcentaje)],
    <Object>['KPI-06', 'Puntos excluidos', d.kpi06.excluidos],
    <Object>['KPI-06', 'Puntos evaluados', d.kpi06.evaluados],
    for (final ItemKpi i in d.kpi06.series)
      <Object>['KPI-06', i.etiqueta, decimal(i.valor)],
  ];
  String celda(Object v) {
    final s = v.toString();
    return s.contains(RegExp('[;"\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  return '﻿${filas.map((List<Object> f) => f.map(celda).join(';')).join('\r\n')}\r\n';
}

final kpisRepositoryProvider = Provider<KpisRepository>(
  (Ref ref) => KpisRepository(ref.watch(apiClientProvider)),
);
