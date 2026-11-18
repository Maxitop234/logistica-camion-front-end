import '../domain/kpi_dashboard.dart';

/// Tablero de ejemplo mientras el backend responde 404 en
/// `/kpis/dashboard`. Los valores son fijos y deterministas (no aleatorios)
/// y las series siguen los periodos del filtro.

const List<String> _meses = <String>[
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Etiquetas de los periodos entre las dos fechas (máximo 16).
List<String> periodosEntre(DateTime inicio, DateTime fin, Agrupacion a) {
  final etiquetas = <String>[];
  var d = inicio;
  while (!d.isAfter(fin) && etiquetas.length < 16) {
    switch (a) {
      case Agrupacion.semana:
        final semana = ((d.difference(DateTime(d.year)).inDays) ~/ 7) + 1;
        etiquetas.add('S$semana ${d.year}');
        d = d.add(const Duration(days: 7));
      case Agrupacion.mes:
        etiquetas.add('${_meses[d.month - 1]} ${d.year}');
        d = DateTime(d.year, d.month + 1);
      case Agrupacion.trimestre:
        final t = (d.month - 1) ~/ 3 + 1;
        etiquetas.add('T$t ${d.year}');
        d = DateTime(d.year, t * 3 + 1);
      case Agrupacion.anio:
        etiquetas.add('${d.year}');
        d = DateTime(d.year + 1);
    }
  }
  return etiquetas;
}

KpiDashboard kpiDashboardEjemplo(FiltroKpi f) {
  final periodos = periodosEntre(f.fechaInicio, f.fechaFin, f.agrupacion);
  final escala = switch (f.agrupacion) {
    Agrupacion.semana => 1.0,
    Agrupacion.mes => 4.3,
    Agrupacion.trimestre => 13.0,
    Agrupacion.anio => 52.0,
  };
  final puntos = <ItemKpi>[
    for (var i = 0; i < periodos.length; i++)
      ItemKpi(
        etiqueta: periodos[i],
        valor: ((28 + (i * 7) % 11 + i * 1.5) * escala).roundToDouble(),
      ),
  ];
  final total = puntos.fold<double>(0, (double s, ItemKpi p) => s + p.valor);
  final excluidos = <ItemKpi>[
    for (var i = 0; i < periodos.length; i++)
      ItemKpi(etiqueta: periodos[i], valor: 52.0 + (i * 5) % 13),
  ];
  final promedioExcluidos = excluidos.isEmpty
      ? 0.0
      : excluidos.fold<double>(0, (double s, ItemKpi p) => s + p.valor) /
            excluidos.length;
  final evaluados = (total / (1 - promedioExcluidos / 100)).round();

  return KpiDashboard(
    kpi01: const Kpi01(
      promedioMin: 142,
      lineaBaseMin: 160,
      porChofer: <ItemKpi>[
        ItemKpi(etiqueta: 'Pedro Ejemplo Soto', valor: 128, cantidad: 14),
        ItemKpi(etiqueta: 'Camila Ejemplo Rojas', valor: 139, cantidad: 12),
        ItemKpi(etiqueta: 'Luis Ejemplo Muñoz', valor: 151, cantidad: 11),
        ItemKpi(etiqueta: 'Daniela Ejemplo Vega', valor: 147, cantidad: 9),
      ],
      porCamion: <ItemKpi>[
        ItemKpi(etiqueta: 'AA1111', valor: 133, cantidad: 16),
        ItemKpi(etiqueta: 'BB2222', valor: 141, cantidad: 15),
        ItemKpi(etiqueta: 'CC3333', valor: 155, cantidad: 15),
      ],
    ),
    kpi02: const Kpi02(
      promedioMin: 11.4,
      umbralMin: 25,
      tramosAnomalos: <TramoAnomalo>[
        TramoAnomalo(
          rutaId: 87,
          desde: 'Feria Pinto',
          hasta: 'Universidad de La Frontera',
          minutos: 38,
        ),
        TramoAnomalo(
          rutaId: 91,
          desde: 'Pueblo Nuevo',
          hasta: 'Condominio Los Pablos',
          minutos: 31,
        ),
        TramoAnomalo(
          rutaId: 95,
          desde: 'Mall Portal Temuco',
          hasta: 'Estadio Germán Becker',
          minutos: 27,
        ),
      ],
    ),
    kpi03: Kpi03(
      total: total.round(),
      anterior: (total * 0.92).round(),
      series: puntos,
    ),
    kpi04: Kpi04(
      choferes: <ItemKpi>[
        ItemKpi(
          etiqueta: 'Pedro Ejemplo Soto',
          valor: (total * 0.31).roundToDouble(),
        ),
        ItemKpi(
          etiqueta: 'Camila Ejemplo Rojas',
          valor: (total * 0.27).roundToDouble(),
        ),
        ItemKpi(
          etiqueta: 'Daniela Ejemplo Vega',
          valor: (total * 0.23).roundToDouble(),
        ),
        ItemKpi(
          etiqueta: 'Luis Ejemplo Muñoz',
          valor: (total * 0.19).roundToDouble(),
        ),
      ],
      camiones: <ItemKpi>[
        ItemKpi(etiqueta: 'AA1111', valor: (total * 0.38).roundToDouble()),
        ItemKpi(etiqueta: 'BB2222', valor: (total * 0.34).roundToDouble()),
        ItemKpi(etiqueta: 'CC3333', valor: (total * 0.28).roundToDouble()),
      ],
    ),
    kpi05: const Kpi05(
      desviacionPromedioMin: 4.2,
      porRuta: <ItemKpi>[
        ItemKpi(etiqueta: 'Ruta #87', valor: 9.5),
        ItemKpi(etiqueta: 'Ruta #89', valor: -2.0),
        ItemKpi(etiqueta: 'Ruta #91', valor: 6.8),
        ItemKpi(etiqueta: 'Ruta #93', valor: 1.4),
        ItemKpi(etiqueta: 'Ruta #95', valor: -4.1),
      ],
    ),
    kpi06: Kpi06(
      porcentaje: double.parse(promedioExcluidos.toStringAsFixed(1)),
      excluidos: evaluados - total.round(),
      evaluados: evaluados,
      series: excluidos,
    ),
  );
}
