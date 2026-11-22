/// Alertas y recomendaciones derivadas de los indicadores, tal como las
/// entrega `GET /api/v1/kpis/alertas?fecha_inicio&fecha_fin`:
///
/// ```json
/// {"data": [{"id": "desborde-12-2026-11-18", "tipo": "desborde",
///            "severidad": "alta", "titulo": "…", "detalle": "…",
///            "recomendacion": "…", "kpi": "KPI-06"}]}
/// ```
///
/// Las reglas (umbrales, corrección de horas, reprogramación) las calcula el
/// backend; la app las muestra para que el administrador decida.
library;

/// Grupo del panel al que pertenece una alerta.
enum CategoriaAlerta {
  horas('Horas estimadas', 'Desviación frente a las horas estimadas (KPI-07)'),
  operacion(
    'Paradas omitidas y desbordes',
    'Puntos que deben entrar con prioridad a la próxima ruta',
  ),
  sensores('Salud de sensores', 'Dispositivos ESP32 que necesitan revisión');

  const CategoriaAlerta(this.titulo, this.descripcion);

  final String titulo;
  final String descripcion;
}

/// Tipos de alerta que entrega el backend.
enum TipoAlerta {
  desviacionEta('desviacion_eta', CategoriaAlerta.horas),
  paradaOmitida('parada_omitida', CategoriaAlerta.operacion),
  desborde('desborde', CategoriaAlerta.operacion),
  sensorSinReporte('sensor_sin_reporte', CategoriaAlerta.sensores),
  bateriaBaja('bateria_baja', CategoriaAlerta.sensores),
  lecturasInvalidas('lecturas_invalidas', CategoriaAlerta.sensores),
  sensorPendiente('sensor_pendiente', CategoriaAlerta.sensores);

  const TipoAlerta(this.api, this.categoria);

  final String api;
  final CategoriaAlerta categoria;

  static TipoAlerta? fromApi(String? v) {
    for (final TipoAlerta t in TipoAlerta.values) {
      if (t.api == v) {
        return t;
      }
    }
    return null;
  }
}

/// Prioridad de la alerta (ordenadas de mayor a menor).
enum Severidad {
  alta('Prioridad alta'),
  media('Prioridad media'),
  baja('Informativa');

  const Severidad(this.etiqueta);

  final String etiqueta;

  static Severidad fromApi(String? v) => switch (v) {
    'alta' => Severidad.alta,
    'media' => Severidad.media,
    _ => Severidad.baja,
  };
}

class AlertaKpi {
  const AlertaKpi({
    required this.id,
    required this.tipo,
    required this.severidad,
    required this.titulo,
    required this.detalle,
    required this.recomendacion,
    this.kpi,
    this.gravedad = 0,
  });

  /// Devuelve null si el tipo no es conocido (versiones futuras del backend).
  static AlertaKpi? fromJson(Map<String, dynamic> j) {
    final tipo = TipoAlerta.fromApi(j['tipo'] as String?);
    if (tipo == null) {
      return null;
    }
    return AlertaKpi(
      id: j['id'].toString(),
      tipo: tipo,
      severidad: Severidad.fromApi(j['severidad'] as String?),
      titulo: j['titulo'] as String,
      detalle: (j['detalle'] as String?) ?? '',
      recomendacion: (j['recomendacion'] as String?) ?? '',
      kpi: j['kpi'] as String?,
      gravedad: (j['gravedad'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Identificador estable (sirve para recordar las ya revisadas).
  final String id;
  final TipoAlerta tipo;
  final Severidad severidad;
  final String titulo;
  final String detalle;
  final String recomendacion;

  /// Indicador relacionado (p. ej. "KPI-05"), si aplica.
  final String? kpi;

  /// Qué tan grave es frente a otras alertas del mismo tipo (veces superado,
  /// minutos de desvío, horas sin reporte…); 0 si el servidor no lo informa.
  final double gravedad;
}
