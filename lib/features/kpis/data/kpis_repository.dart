import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/kpi_dashboard.dart';

/// Formatos exportables desde el backend (`GET /api/v1/exportaciones`).
enum FormatoReporte {
  pdf('PDF'),
  xlsx('Excel (.xlsx)'),
  csv('CSV');

  const FormatoReporte(this.etiqueta);

  final String etiqueta;
}

/// Conjuntos de datos que se pueden exportar, en el orden en que se muestran.
const Map<String, String> conjuntosExportables = <String, String>{
  'kpis': 'KPI y sus datos',
  'choferes': 'Choferes',
  'camiones': 'Camiones',
  'puntos': 'Puntos de reciclaje',
  'rutas': 'Rutas y paradas',
  'recolecciones': 'Recolecciones',
  'lecturas': 'Lecturas de sensores',
  'combustible': 'Cargas de combustible',
  'desvios': 'Desvíos',
  'contenedores': 'Contenedores más visitados y que más se llenan',
  'rendimiento_choferes': 'Rendimiento por chofer',
  'rendimiento_camiones': 'Rendimiento por camión',
};

/// Lo elegido en el diálogo de exportación.
class SeleccionExportacion {
  const SeleccionExportacion({
    required this.formato,
    required this.conjuntos,
    this.kpis = const <String>[],
  });

  final FormatoReporte formato;
  final List<String> conjuntos;

  /// Vacío = todos los KPI.
  final List<String> kpis;
}

/// Archivo descargado del backend listo para guardar.
class Reporte {
  const Reporte({
    required this.nombre,
    required this.bytes,
    required this.tipo,
  });

  final String nombre;
  final List<int> bytes;
  final String tipo;
}

/// Repositorio REST de KPI, parámetros operativos y exportación PDF/CSV.
class KpisRepository {
  const KpisRepository(this._api);

  final ApiClient _api;

  String _query(FiltroKpi f) => Uri(
    queryParameters: <String, String>{
      'fecha_inicio': fechaApi(f.fechaInicio),
      'fecha_fin': fechaApi(f.fechaFin),
      'agrupacion': f.agrupacion.name,
    },
  ).query;

  Future<ConOrigen<KpiDashboard>> dashboard(FiltroKpi filtro) async {
    try {
      final json = await _api.send('GET', '/kpis/dashboard?${_query(filtro)}');
      if (json is! Map<String, dynamic> ||
          json['data'] is! Map<String, dynamic>) {
        return const ConOrigen<KpiDashboard>(KpiDashboard.vacio());
      }
      return ConOrigen<KpiDashboard>(
        KpiDashboard.fromJson(json['data'] as Map<String, dynamic>),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const ConOrigen<KpiDashboard>(KpiDashboard.vacio());
      }
      rethrow;
    }
  }

  Future<List<ParametroOperativoKpi>> guardarParametros(
    Map<String, double> valores,
  ) async {
    final json = await _api.send(
      'PUT',
      '/kpis/parametros',
      body: valores,
    ) as Map<String, dynamic>;
    final data = json['data'] as List<dynamic>? ?? const <dynamic>[];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ParametroOperativoKpi.fromJson)
        .toList();
  }

  Future<Reporte> exportar(FiltroKpi filtro, SeleccionExportacion s) async {
    final consulta = Uri(
      queryParameters: <String, String>{
        'conjuntos': s.conjuntos.join(','),
        'formato': s.formato.name,
        'fecha_inicio': fechaApi(filtro.fechaInicio),
        'fecha_fin': fechaApi(filtro.fechaFin),
        if (s.kpis.isNotEmpty) 'kpis': s.kpis.join(','),
      },
    ).query;
    final archivo = await _api.download('/exportaciones?$consulta');
    return Reporte(
      nombre:
          archivo.nombre ??
          'ecoruta_${fechaApi(filtro.fechaInicio)}_'
              '${fechaApi(filtro.fechaFin)}.${s.formato.name}',
      bytes: archivo.bytes,
      tipo: archivo.tipo,
    );
  }
}

final kpisRepositoryProvider = Provider<KpisRepository>(
  (Ref ref) => KpisRepository(ref.watch(apiClientProvider)),
);
