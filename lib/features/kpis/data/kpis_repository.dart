import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/kpi_dashboard.dart';

/// Formatos del reporte exportable desde el backend (`GET /api/v1/kpis/exportar`).
enum FormatoReporte {
  pdf('PDF', 'application/pdf'),
  csv('CSV', 'text/csv');

  const FormatoReporte(this.etiqueta, this.tipo);

  final String etiqueta;
  final String tipo;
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

  Future<Reporte> exportar(FiltroKpi filtro, FormatoReporte formato) async {
    final nombre =
        'kpis_${fechaApi(filtro.fechaInicio)}_${fechaApi(filtro.fechaFin)}'
        '.${formato.name}';
    final archivo = await _api.download(
      '/kpis/exportar?${_query(filtro, formato)}',
    );
    return Reporte(
      nombre: archivo.nombre ?? nombre,
      bytes: archivo.bytes,
      tipo: archivo.tipo,
    );
  }
}

final kpisRepositoryProvider = Provider<KpisRepository>(
  (Ref ref) => KpisRepository(ref.watch(apiClientProvider)),
);
