/// Modelos de dominio del tablero de 11 KPI de negocio (`/api/v1/kpis/*`).
library;

/// Agrupación temporal para las series de tendencia.
enum Agrupacion {
  dia('Por día'),
  semana('Por semana'),
  mes('Por mes');

  const Agrupacion(this.etiqueta);

  final String etiqueta;
}

/// Las 4 categorías de negocio en las que se agrupan los 11 KPI.
enum CategoriaKpi {
  costos('costos', 'Costos'),
  nivelServicio('nivel_servicio', 'Nivel de servicio'),
  operacion('operacion', 'Operación'),
  choferes('choferes', 'Choferes');

  const CategoriaKpi(this.api, this.titulo);

  final String api;
  final String titulo;

  static CategoriaKpi fromApi(String? value) {
    for (final CategoriaKpi c in CategoriaKpi.values) {
      if (c.api == value) {
        return c;
      }
    }
    return CategoriaKpi.costos;
  }
}

/// Estado del semáforo de cumplimiento de meta.
enum SemaforoKpi {
  cumple('Cumple'),
  cerca('Cerca'),
  noCumple('No cumple'),
  sinDatos('Sin datos');

  const SemaforoKpi(this.etiqueta);

  final String etiqueta;

  static SemaforoKpi fromApi(String? value) => switch (value) {
    'cumple' => SemaforoKpi.cumple,
    'cerca' => SemaforoKpi.cerca,
    'no_cumple' => SemaforoKpi.noCumple,
    _ => SemaforoKpi.sinDatos,
  };
}

/// Vistas disponibles dentro de cada tarjeta KPI (solo se muestran las pertinentes).
enum VistaKpi {
  linea('Tendencia'),
  barras('Comparación'),
  tabla('Detalle');

  const VistaKpi(this.etiqueta);

  final String etiqueta;

  static VistaKpi? fromApi(String value) => switch (value) {
    'linea' => VistaKpi.linea,
    'barras' => VistaKpi.barras,
    'tabla' => VistaKpi.tabla,
    _ => null,
  };
}

/// Filtro activo del tablero (rango de fechas y agrupación).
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

/// Punto o barra genérico de una serie de KPI.
class ItemKpi {
  const ItemKpi({
    required this.etiqueta,
    required this.valor,
    this.unidad = '',
    this.detalle,
  });

  factory ItemKpi.fromJson(Map<String, dynamic> j) => ItemKpi(
    etiqueta: (j['etiqueta'] as String?) ?? '',
    valor: _num(j['valor']),
    unidad: (j['unidad'] as String?) ?? '',
    detalle: j['detalle'] as String?,
  );

  final String etiqueta;
  final double valor;
  final String unidad;
  final String? detalle;
}

/// Parámetro operativo editable por el administrador (con marca de referencia).
class ParametroOperativoKpi {
  const ParametroOperativoKpi({
    required this.clave,
    required this.etiqueta,
    required this.descripcion,
    required this.valor,
    required this.unidad,
    required this.esReferencia,
    required this.min,
    required this.max,
  });

  factory ParametroOperativoKpi.fromJson(Map<String, dynamic> j) =>
      ParametroOperativoKpi(
        clave: (j['clave'] as String?) ?? '',
        etiqueta: (j['etiqueta'] as String?) ?? '',
        descripcion: (j['descripcion'] as String?) ?? '',
        valor: _num(j['valor']),
        unidad: (j['unidad'] as String?) ?? '',
        esReferencia: (j['es_referencia'] as bool?) ?? true,
        min: _num(j['min']),
        max: _num(j['max']),
      );

  final String clave;
  final String etiqueta;
  final String descripcion;
  final double valor;
  final String unidad;
  final bool esReferencia;
  final double min;
  final double max;
}

/// Métrica base que compone un KPI (se muestra en el desplegable «Métricas usadas»).
class MetricaBaseKpi {
  const MetricaBaseKpi({
    required this.nombre,
    required this.valor,
    required this.valorNumerico,
    required this.unidad,
    required this.esReferencia,
    required this.serie,
  });

  factory MetricaBaseKpi.fromJson(Map<String, dynamic> j) => MetricaBaseKpi(
    nombre: (j['nombre'] as String?) ?? '',
    valor: (j['valor'] as String?) ?? '—',
    valorNumerico: _num(j['valor_numerico']),
    unidad: (j['unidad'] as String?) ?? '',
    esReferencia: (j['es_referencia'] as bool?) ?? false,
    serie: _items(j['serie']),
  );

  final String nombre;
  final String valor;
  final double valorNumerico;
  final String unidad;
  final bool esReferencia;
  final List<ItemKpi> serie;
}

/// Tabla detallada de un KPI.
class TablaKpi {
  const TablaKpi({required this.columnas, required this.filas});

  const TablaKpi.vacia()
    : columnas = const <String>[],
      filas = const <List<String>>[];

  factory TablaKpi.fromJson(Map<String, dynamic>? j) {
    if (j == null) {
      return const TablaKpi.vacia();
    }
    final cols = (j['columnas'] as List<dynamic>? ?? const <dynamic>[])
        .map((Object? e) => e.toString())
        .toList();
    final rows = (j['filas'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<List<dynamic>>()
        .map((List<dynamic> r) => r.map((Object? c) => c.toString()).toList())
        .toList();
    return TablaKpi(columnas: cols, filas: rows);
  }

  final List<String> columnas;
  final List<List<String>> filas;

  bool get tieneDatos => columnas.isNotEmpty && filas.isNotEmpty;
}

/// Un indicador de negocio calculado en el backend (`KPI-01` .. `KPI-11`).
class IndicadorKpi {
  const IndicadorKpi({
    required this.id,
    required this.categoria,
    required this.titulo,
    required this.esProyeccion,
    required this.sinDatosSuficientes,
    required this.mensajeSinDatos,
    required this.valor,
    required this.unidad,
    required this.valorFormateado,
    required this.meta,
    required this.metaNumerica,
    required this.semaforo,
    required this.tendenciaPct,
    required this.tendenciaPositiva,
    required this.interpretacion,
    required this.comoSeCalcula,
    required this.vistasDisponibles,
    required this.seriesLinea,
    required this.comparacionBarras,
    required this.tabla,
    required this.metricasUsadas,
  });

  factory IndicadorKpi.fromJson(Map<String, dynamic> j) {
    final vistasRaw =
        (j['vistas_disponibles'] as List<dynamic>? ?? const <dynamic>[])
            .map((Object? v) => VistaKpi.fromApi(v.toString()))
            .whereType<VistaKpi>()
            .toList();
    return IndicadorKpi(
      id: (j['id'] as String?) ?? '',
      categoria: CategoriaKpi.fromApi(j['categoria'] as String?),
      titulo: (j['titulo'] as String?) ?? '',
      esProyeccion: (j['es_proyeccion'] as bool?) ?? false,
      sinDatosSuficientes: (j['sin_datos_suficientes'] as bool?) ?? true,
      mensajeSinDatos:
          (j['mensaje_sin_datos'] as String?) ??
          'Aún no hay datos suficientes para este período',
      valor: j['valor'] == null ? null : _num(j['valor']),
      unidad: (j['unidad'] as String?) ?? '',
      valorFormateado: j['valor_formateado'] as String?,
      meta: (j['meta'] as String?) ?? '',
      metaNumerica: j['meta_numerica'] == null
          ? null
          : _num(j['meta_numerica']),
      semaforo: SemaforoKpi.fromApi(j['semaforo'] as String?),
      tendenciaPct: j['tendencia_pct'] == null
          ? null
          : _num(j['tendencia_pct']),
      tendenciaPositiva: j['tendencia_positiva'] as bool?,
      interpretacion: (j['interpretacion'] as String?) ?? '',
      comoSeCalcula: (j['como_se_calcula'] as String?) ?? '',
      vistasDisponibles: vistasRaw,
      seriesLinea: _items(j['series_linea']),
      comparacionBarras: _items(j['comparacion_barras']),
      tabla: TablaKpi.fromJson(j['tabla'] as Map<String, dynamic>?),
      metricasUsadas:
          (j['metricas_usadas'] as List<dynamic>? ?? const <dynamic>[])
              .whereType<Map<String, dynamic>>()
              .map(MetricaBaseKpi.fromJson)
              .toList(),
    );
  }

  final String id;
  final CategoriaKpi categoria;
  final String titulo;
  final bool esProyeccion;
  final bool sinDatosSuficientes;
  final String mensajeSinDatos;
  final double? valor;
  final String unidad;
  final String? valorFormateado;
  final String meta;
  final double? metaNumerica;
  final SemaforoKpi semaforo;
  final double? tendenciaPct;
  final bool? tendenciaPositiva;
  final String interpretacion;
  final String comoSeCalcula;
  final List<VistaKpi> vistasDisponibles;
  final List<ItemKpi> seriesLinea;
  final List<ItemKpi> comparacionBarras;
  final TablaKpi tabla;
  final List<MetricaBaseKpi> metricasUsadas;

  /// Devuelve solo las vistas que además tienen contenido renderizable.
  List<VistaKpi> get vistasConContenido {
    if (sinDatosSuficientes) {
      return const <VistaKpi>[];
    }
    return <VistaKpi>[
      for (final VistaKpi v in vistasDisponibles)
        if (switch (v) {
          VistaKpi.linea => seriesLinea.isNotEmpty,
          VistaKpi.barras => comparacionBarras.isNotEmpty,
          VistaKpi.tabla => tabla.tieneDatos,
        })
          v,
    ];
  }
}

/// Respuesta completa del tablero de KPI (`GET /api/v1/kpis/dashboard`).
class KpiDashboard {
  const KpiDashboard({
    required this.parametros,
    required this.tieneValoresReferencia,
    required this.kpis,
  });

  const KpiDashboard.vacio()
    : parametros = const <ParametroOperativoKpi>[],
      tieneValoresReferencia = false,
      kpis = const <IndicadorKpi>[];

  factory KpiDashboard.fromJson(Map<String, dynamic> j) => KpiDashboard(
    parametros: (j['parametros'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(ParametroOperativoKpi.fromJson)
        .toList(),
    tieneValoresReferencia: (j['tiene_valores_referencia'] as bool?) ?? false,
    kpis: (j['kpis'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(IndicadorKpi.fromJson)
        .toList(),
  );

  final List<ParametroOperativoKpi> parametros;
  final bool tieneValoresReferencia;
  final List<IndicadorKpi> kpis;

  List<IndicadorKpi> porCategoria(CategoriaKpi categoria) =>
      kpis.where((IndicadorKpi k) => k.categoria == categoria).toList();
}

double _num(Object? v) => v == null ? 0 : double.parse(v.toString());

List<ItemKpi> _items(Object? raw) =>
    (raw as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(ItemKpi.fromJson)
        .toList();
