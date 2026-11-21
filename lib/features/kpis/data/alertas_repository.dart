import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/alerta_kpi.dart';
import '../domain/kpi_dashboard.dart';

/// Alertas y recomendaciones reales del período (`GET /api/v1/kpis/alertas`).
class AlertasRepository {
  const AlertasRepository(this._api);

  final ApiClient _api;

  Future<ConOrigen<List<AlertaKpi>>> listar(FiltroKpi f) async {
    final query = Uri(
      queryParameters: <String, String>{
        'fecha_inicio': fechaApi(f.fechaInicio),
        'fecha_fin': fechaApi(f.fechaFin),
      },
    ).query;
    try {
      final json = await _api.send('GET', '/kpis/alertas?$query');
      if (json is! Map<String, dynamic> || json['data'] is! List<dynamic>) {
        return const ConOrigen<List<AlertaKpi>>(<AlertaKpi>[]);
      }
      final data = json['data'] as List<dynamic>;
      return ConOrigen<List<AlertaKpi>>(
        _ordenar(<AlertaKpi>[
          for (final Object? e in data)
            if (e is Map<String, dynamic>) ?AlertaKpi.fromJson(e),
        ]),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        return const ConOrigen<List<AlertaKpi>>(<AlertaKpi>[]);
      }
      rethrow;
    }
  }

  /// Primero las de mayor prioridad, manteniendo el orden del backend.
  List<AlertaKpi> _ordenar(List<AlertaKpi> a) {
    final indexadas = a.indexed.toList()
      ..sort(((int, AlertaKpi) x, (int, AlertaKpi) y) {
        final s = x.$2.severidad.index.compareTo(y.$2.severidad.index);
        return s != 0 ? s : x.$1.compareTo(y.$1);
      });
    return <AlertaKpi>[for (final (int, AlertaKpi) e in indexadas) e.$2];
  }
}

final alertasRepositoryProvider = Provider<AlertasRepository>(
  (Ref ref) => AlertasRepository(ref.watch(apiClientProvider)),
);
