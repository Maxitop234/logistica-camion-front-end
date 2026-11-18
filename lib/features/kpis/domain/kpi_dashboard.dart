/// Indicadores de gestión KPI-01 a KPI-06 tal como los entrega
/// `GET /api/v1/kpis/dashboard?fecha_inicio&fecha_fin&agrupacion`.
///
/// Forma esperada de `data`:
/// ```json
/// {
///   "kpi_01": {"promedio_min": 142.5, "linea_base_min": 160,
///              "por_chofer": [{"id": 1, "nombre": "…", "rutas": 12, "promedio_min": 138}],
///              "por_camion": [{"id": 1, "patente": "…", "rutas": 12, "promedio_min": 140}]},
///   "kpi_02": {"promedio_min": 11.4, "umbral_anomalo_min": 25,
///              "tramos_anomalos": [{"ruta_id": 9, "desde": "…", "hasta": "…", "minutos": 38}]},
///   "kpi_03": {"total": 412, "total_periodo_anterior": 380,
///              "series": [{"periodo": "2026-11", "etiqueta": "nov 2026", "puntos": 140}]},
///   "kpi_04": {"choferes": [{"id": 1, "nombre": "…", "puntos": 120}],
///              "camiones": [{"id": 1, "patente": "…", "puntos": 130}]},
///   "kpi_05": {"desviacion_promedio_min": 4.2, "rango_aceptable_min": null,
///              "por_ruta": [{"ruta_id": 9, "fecha": "2026-11-18", "desviacion_min": -3.5}]},
///   "kpi_06": {"porcentaje": 58.3, "puntos_excluidos": 700, "puntos_evaluados": 1200,
///              "series": [{"periodo": "2026-11", "etiqueta": "nov 2026", "porcentaje": 61.2}]}
/// }
/// ```
library;

/// Los seis indicadores, con su código y un nombre corto para el selector.
enum KpiId {
  kpi01('KPI-01', 'Tiempo de ruta'),
  kpi02('KPI-02', 'Tiempo entre puntos'),
  kpi03('KPI-03', 'Puntos vaciados'),
  kpi04('KPI-04', 'Ranking'),
  kpi05('KPI-05', 'Desviación'),
  kpi06('KPI-06', 'Excluidos');

  const KpiId(this.codigo, this.nombreCorto);

  final String codigo;
  final String nombreCorto;
}

/// Agrupación temporal de las series.
enum Agrupacion {
  semana('Semana'),
  mes('Mes'),
  trimestre('Trimestre'),
  anio('Año');

  const Agrupacion(this.etiqueta);

  final String etiqueta;
}

/// Un valor con su etiqueta (fila de un ranking o barra de una serie).
class ItemKpi {
  const ItemKpi({required this.etiqueta, required this.valor, this.cantidad});

  final String etiqueta;
  final double valor;

  /// Dato auxiliar (p. ej. número de rutas que componen el promedio).
  final int? cantidad;
}

double _num(Object? v) => v == null ? 0 : double.parse(v.toString());

double? _numONull(Object? v) => v == null ? null : double.parse(v.toString());

List<Map<String, dynamic>> _lista(Object? v) =>
    (v as List<dynamic>? ?? <dynamic>[]).cast<Map<String, dynamic>>();

List<ItemKpi> _serie(Object? v, String campo) => <ItemKpi>[
  for (final Map<String, dynamic> e in _lista(v))
    ItemKpi(
      etiqueta: (e['etiqueta'] ?? e['periodo']).toString(),
      valor: _num(e[campo]),
    ),
];

/// KPI-01: tiempo promedio de ruta por chofer y camión.
class Kpi01 {
  const Kpi01({
    required this.promedioMin,
    required this.porChofer,
    required this.porCamion,
    this.lineaBaseMin,
  });

  factory Kpi01.fromJson(Map<String, dynamic> j) => Kpi01(
    promedioMin: _num(j['promedio_min']),
    lineaBaseMin: _numONull(j['linea_base_min']),
    porChofer: <ItemKpi>[
      for (final Map<String, dynamic> e in _lista(j['por_chofer']))
        ItemKpi(
          etiqueta: e['nombre'] as String,
          valor: _num(e['promedio_min']),
          cantidad: e['rutas'] as int?,
        ),
    ],
    porCamion: <ItemKpi>[
      for (final Map<String, dynamic> e in _lista(j['por_camion']))
        ItemKpi(
          etiqueta: e['patente'] as String,
          valor: _num(e['promedio_min']),
          cantidad: e['rutas'] as int?,
        ),
    ],
  );

  final double promedioMin;

  /// Promedio del primer mes de operación (línea base).
  final double? lineaBaseMin;
  final List<ItemKpi> porChofer;
  final List<ItemKpi> porCamion;

  /// Variación porcentual respecto a la línea base (negativo = mejora).
  double? get variacionLineaBase => lineaBaseMin == null || lineaBaseMin == 0
      ? null
      : (promedioMin - lineaBaseMin!) / lineaBaseMin! * 100;
}

/// Tramo entre dos paradas con demora anómala.
class TramoAnomalo {
  const TramoAnomalo({
    required this.rutaId,
    required this.desde,
    required this.hasta,
    required this.minutos,
  });

  final int rutaId;
  final String desde;
  final String hasta;
  final double minutos;
}

/// KPI-02: tiempo promedio entre puntos de recolección.
class Kpi02 {
  const Kpi02({
    required this.promedioMin,
    required this.umbralMin,
    required this.tramosAnomalos,
  });

  factory Kpi02.fromJson(Map<String, dynamic> j) => Kpi02(
    promedioMin: _num(j['promedio_min']),
    umbralMin: _num(j['umbral_anomalo_min']),
    tramosAnomalos: <TramoAnomalo>[
      for (final Map<String, dynamic> e in _lista(j['tramos_anomalos']))
        TramoAnomalo(
          rutaId: e['ruta_id'] as int,
          desde: e['desde'] as String,
          hasta: e['hasta'] as String,
          minutos: _num(e['minutos']),
        ),
    ],
  );

  final double promedioMin;
  final double umbralMin;
  final List<TramoAnomalo> tramosAnomalos;
}

/// KPI-03: cantidad de puntos vaciados por periodo.
class Kpi03 {
  const Kpi03({required this.total, required this.series, this.anterior});

  factory Kpi03.fromJson(Map<String, dynamic> j) => Kpi03(
    total: _num(j['total']).round(),
    anterior: _numONull(j['total_periodo_anterior'])?.round(),
    series: _serie(j['series'], 'puntos'),
  );

  final int total;
  final int? anterior;
  final List<ItemKpi> series;

  double? get variacion => anterior == null || anterior == 0
      ? null
      : (total - anterior!) / anterior! * 100;
}

/// KPI-04: ranking de choferes y camiones por puntos atendidos.
class Kpi04 {
  const Kpi04({required this.choferes, required this.camiones});

  factory Kpi04.fromJson(Map<String, dynamic> j) {
    List<ItemKpi> ranking(Object? v, String campo) => <ItemKpi>[
      for (final Map<String, dynamic> e in _lista(v))
        ItemKpi(etiqueta: e[campo] as String, valor: _num(e['puntos'])),
    ]..sort((ItemKpi a, ItemKpi b) => b.valor.compareTo(a.valor));
    return Kpi04(
      choferes: ranking(j['choferes'], 'nombre'),
      camiones: ranking(j['camiones'], 'patente'),
    );
  }

  /// Ordenados de mayor a menor.
  final List<ItemKpi> choferes;
  final List<ItemKpi> camiones;
}

/// KPI-05: desviación entre hora estimada y real de paso por punto.
class Kpi05 {
  const Kpi05({
    required this.desviacionPromedioMin,
    required this.porRuta,
    this.rangoAceptableMin,
  });

  factory Kpi05.fromJson(Map<String, dynamic> j) => Kpi05(
    desviacionPromedioMin: _num(j['desviacion_promedio_min']),
    rangoAceptableMin: _numONull(j['rango_aceptable_min']),
    porRuta: <ItemKpi>[
      for (final Map<String, dynamic> e in _lista(j['por_ruta']))
        ItemKpi(
          etiqueta: 'Ruta #${e['ruta_id']}',
          valor: _num(e['desviacion_min']),
        ),
    ],
  );

  /// Positivo = se llegó más tarde de lo estimado.
  final double desviacionPromedioMin;

  /// Tolerancia ± en minutos; null mientras no se defina con la empresa.
  final double? rangoAceptableMin;
  final List<ItemKpi> porRuta;

  bool? get dentroDelRango => rangoAceptableMin == null
      ? null
      : desviacionPromedioMin.abs() <= rangoAceptableMin!;
}

/// KPI-06: porcentaje de puntos excluidos por estado "no listo".
class Kpi06 {
  const Kpi06({
    required this.porcentaje,
    required this.excluidos,
    required this.evaluados,
    required this.series,
  });

  factory Kpi06.fromJson(Map<String, dynamic> j) => Kpi06(
    porcentaje: _num(j['porcentaje']),
    excluidos: _num(j['puntos_excluidos']).round(),
    evaluados: _num(j['puntos_evaluados']).round(),
    series: _serie(j['series'], 'porcentaje'),
  );

  final double porcentaje;
  final int excluidos;
  final int evaluados;
  final List<ItemKpi> series;
}

/// Tablero completo.
class KpiDashboard {
  const KpiDashboard({
    required this.kpi01,
    required this.kpi02,
    required this.kpi03,
    required this.kpi04,
    required this.kpi05,
    required this.kpi06,
  });

  factory KpiDashboard.fromJson(Map<String, dynamic> j) => KpiDashboard(
    kpi01: Kpi01.fromJson(j['kpi_01'] as Map<String, dynamic>),
    kpi02: Kpi02.fromJson(j['kpi_02'] as Map<String, dynamic>),
    kpi03: Kpi03.fromJson(j['kpi_03'] as Map<String, dynamic>),
    kpi04: Kpi04.fromJson(j['kpi_04'] as Map<String, dynamic>),
    kpi05: Kpi05.fromJson(j['kpi_05'] as Map<String, dynamic>),
    kpi06: Kpi06.fromJson(j['kpi_06'] as Map<String, dynamic>),
  );

  final Kpi01 kpi01;
  final Kpi02 kpi02;
  final Kpi03 kpi03;
  final Kpi04 kpi04;
  final Kpi05 kpi05;
  final Kpi06 kpi06;
}

/// Filtro del tablero.
class FiltroKpi {
  const FiltroKpi({
    required this.fechaInicio,
    required this.fechaFin,
    required this.agrupacion,
  });

  final DateTime fechaInicio;
  final DateTime fechaFin;
  final Agrupacion agrupacion;

  FiltroKpi copyWith({
    DateTime? fechaInicio,
    DateTime? fechaFin,
    Agrupacion? agrupacion,
  }) => FiltroKpi(
    fechaInicio: fechaInicio ?? this.fechaInicio,
    fechaFin: fechaFin ?? this.fechaFin,
    agrupacion: agrupacion ?? this.agrupacion,
  );
}

/// Minutos como texto corto: "47 min" o "2 h 22 min".
String minutosTexto(double minutos) {
  final m = minutos.round();
  if (m.abs() < 60) {
    return '$m min';
  }
  final h = m ~/ 60;
  final r = (m % 60).abs();
  return r == 0 ? '$h h' : '$h h $r min';
}

/// Número con un decimal y coma decimal: 11,4.
String decimal(double v) => v.toStringAsFixed(1).replaceAll('.', ',');
