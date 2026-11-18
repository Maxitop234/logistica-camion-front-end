import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../rutas/data/rutas_repository.dart';
import '../../rutas/domain/planta.dart';
import '../domain/alerta_kpi.dart';
import '../domain/kpi_dashboard.dart';

/// Alertas y recomendaciones del periodo (`/api/v1/kpis/alertas`).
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
      final data = (json as Map<String, dynamic>)['data'] as List<dynamic>;
      return ConOrigen<List<AlertaKpi>>(
        _ordenar(<AlertaKpi>[
          for (final Object? e in data)
            ?AlertaKpi.fromJson(e as Map<String, dynamic>),
        ]),
      );
    } on ApiException catch (e) {
      if (!endpointNoImplementado(e)) {
        rethrow;
      }
      return ConOrigen<List<AlertaKpi>>(
        _ordenar(<AlertaKpi>[...alertasEjemplo]),
        esEjemplo: true,
      );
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

/// Alertas de ejemplo mientras el backend responde 404 en `/kpis/alertas`.
/// Coinciden con los datos de ejemplo del tablero y del mapa de flota.
const List<AlertaKpi> alertasEjemplo = <AlertaKpi>[
  AlertaKpi(
    id: 'eta-poniente',
    tipo: TipoAlerta.desviacionEta,
    severidad: Severidad.media,
    titulo: 'Llegadas tarde en el sector poniente',
    detalle:
        'Las rutas #87 y #91 llegaron en promedio 8,2 min después de la hora '
        'estimada a sus paradas.',
    recomendacion:
        'Sumar 8 min a las horas estimadas de las paradas del sector poniente '
        'al generar las próximas rutas.',
    kpi: 'KPI-05',
  ),
  AlertaKpi(
    id: 'eta-plc',
    tipo: TipoAlerta.desviacionEta,
    severidad: Severidad.baja,
    titulo: 'Llegadas antes de lo estimado en Padre Las Casas',
    detalle:
        'La ruta #95 llegó en promedio 4,1 min antes de lo estimado a sus '
        'paradas.',
    recomendacion:
        'Restar 4 min a las horas estimadas de ese sector para no sobrestimar '
        'la jornada.',
    kpi: 'KPI-05',
  ),
  AlertaKpi(
    id: 'omitidas-91',
    tipo: TipoAlerta.paradaOmitida,
    severidad: Severidad.alta,
    titulo: '3 paradas omitidas en la ruta #91',
    detalle:
        'Pueblo Nuevo, Feria Pinto y Plaza Aníbal Pinto quedaron sin '
        'recolectar al finalizar la ruta.',
    recomendacion:
        'Incluirlas con prioridad en la próxima ruta del sector centro.',
  ),
  AlertaKpi(
    id: 'desborde-feria-pinto',
    tipo: TipoAlerta.desborde,
    severidad: Severidad.alta,
    titulo: 'Feria Pinto estuvo 26 h lleno',
    detalle:
        'Superó el límite de 12 h en estado lleno antes de ser vaciado; hay '
        'riesgo de desborde.',
    recomendacion:
        'Priorizarlo en la próxima ruta y evaluar aumentar su frecuencia o '
        'su capacidad.',
    kpi: 'KPI-06',
  ),
  AlertaKpi(
    id: 'sensor-pueblo-nuevo',
    tipo: TipoAlerta.sensorSinReporte,
    severidad: Severidad.alta,
    titulo: 'Sensor de Pueblo Nuevo sin reportar',
    detalle: 'El ESP32 no envía lecturas hace 5 h 12 min.',
    recomendacion:
        'Revisar el dispositivo en terreno. Mientras tanto, ese punto no '
        'puede filtrarse por nivel de llenado.',
  ),
  AlertaKpi(
    id: 'bateria-pueblo-nuevo',
    tipo: TipoAlerta.bateriaBaja,
    severidad: Severidad.media,
    titulo: 'Batería baja en Pueblo Nuevo (3,22 V)',
    detalle: 'Está bajo el mínimo recomendado de 3,40 V.',
    recomendacion: 'Programar el cambio de batería en la próxima visita.',
  ),
];
