import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../importaciones/data/importaciones_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/reporte.dart';

/// Formatos en que se descarga lo que se ve en Reportes.
enum FormatoDescargaReporte { xlsx, csv }

/// Repositorio REST de la sección Reportes: catálogo de tablas, vista previa con
/// filtros, descarga de lo filtrado y plantillas de importación.
class ReportesRepository {
  const ReportesRepository(this._api);

  final ApiClient _api;

  Future<List<TablaReporte>> catalogo() async {
    final json = await _api.send('GET', '/reportes');
    final data = json is Map<String, dynamic> ? json['data'] : null;
    return (data as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(TablaReporte.fromJson)
        .toList();
  }

  /// Primeras filas de la tabla con los filtros y el orden de [consulta].
  Future<VistaPreviaReporte> vistaPrevia(ConsultaReporte consulta) async {
    final json = await _api.send(
      'GET',
      '/reportes/${consulta.tabla.clave}?${consulta.consultaDeVistaPrevia}',
    );
    return VistaPreviaReporte.fromJson(
      json is Map<String, dynamic> ? json : const <String, dynamic>{},
    );
  }

  /// La tabla completa con los filtros y el orden de [consulta].
  Future<ArchivoDescargado> descargar(
    ConsultaReporte consulta,
    FormatoDescargaReporte formato,
  ) async {
    final query = Uri(
      queryParameters: <String, String>{
        'tabla': consulta.tabla.clave,
        'formato': formato.name,
        ...consulta.parametros,
      },
    ).query;
    final archivo = await _api.download('/exportaciones?$query');
    return ArchivoDescargado(
      bytes: archivo.bytes,
      tipo: archivo.tipo,
      nombre:
          archivo.nombre ??
          '${consulta.tabla.clave}_${fechaApi(consulta.desde)}_'
              '${fechaApi(consulta.hasta)}.${formato.name}',
    );
  }

  /// Planilla vacía con los encabezados que la importación reconoce sola.
  Future<ArchivoDescargado> plantilla(TipoImportacion tipo) async {
    final archivo = await _api.download(
      '/importaciones/${tipo.name}/plantilla',
    );
    return ArchivoDescargado(
      bytes: archivo.bytes,
      tipo: archivo.tipo,
      nombre: archivo.nombre ?? 'plantilla_${tipo.name}.xlsx',
    );
  }
}

final reportesRepositoryProvider = Provider<ReportesRepository>(
  (Ref ref) => ReportesRepository(ref.watch(apiClientProvider)),
);
