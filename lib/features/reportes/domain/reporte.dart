import '../../rutas/domain/planta.dart';

/// Cómo se elige el valor de un filtro.
enum TipoFiltroReporte {
  seleccion,
  booleano,
  texto;

  static TipoFiltroReporte desde(Object? valor) => switch (valor) {
    'booleano' => TipoFiltroReporte.booleano,
    'texto' => TipoFiltroReporte.texto,
    _ => TipoFiltroReporte.seleccion,
  };
}

class OpcionFiltroReporte {
  const OpcionFiltroReporte(this.valor, this.etiqueta);

  factory OpcionFiltroReporte.fromJson(Map<String, dynamic> json) =>
      OpcionFiltroReporte(
        '${json['valor'] ?? ''}',
        '${json['etiqueta'] ?? json['valor'] ?? ''}',
      );

  /// Siempre como texto: así viaja en la consulta (`filtros[clave]=valor`).
  final String valor;
  final String etiqueta;
}

/// Filtro que declara una tabla (`GET /reportes`).
class FiltroReporte {
  const FiltroReporte({
    required this.clave,
    required this.etiqueta,
    required this.tipo,
    this.opciones = const <OpcionFiltroReporte>[],
  });

  factory FiltroReporte.fromJson(Map<String, dynamic> json) => FiltroReporte(
    clave: '${json['clave'] ?? ''}',
    etiqueta: '${json['etiqueta'] ?? json['clave'] ?? ''}',
    tipo: TipoFiltroReporte.desde(json['tipo']),
    opciones: (json['opciones'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(OpcionFiltroReporte.fromJson)
        .toList(),
  );

  final String clave;
  final String etiqueta;
  final TipoFiltroReporte tipo;
  final List<OpcionFiltroReporte> opciones;
}

/// Tabla que se puede consultar en la sección Reportes.
class TablaReporte {
  const TablaReporte({
    required this.clave,
    required this.nombre,
    required this.conjunto,
    required this.usaPeriodo,
    required this.columnas,
    this.ordenables = const <String>[],
    this.filtros = const <FiltroReporte>[],
  });

  factory TablaReporte.fromJson(Map<String, dynamic> json) => TablaReporte(
    clave: '${json['clave'] ?? ''}',
    nombre: '${json['nombre'] ?? json['clave'] ?? ''}',
    conjunto: '${json['conjunto'] ?? json['clave'] ?? ''}',
    usaPeriodo: json['usa_periodo'] == true,
    columnas: _textos(json['columnas']),
    ordenables: _textos(json['ordenables']),
    filtros: (json['filtros'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(FiltroReporte.fromJson)
        .toList(),
  );

  final String clave;
  final String nombre;

  /// Conjunto de `/exportaciones` que la contiene (paradas → rutas).
  final String conjunto;

  /// Choferes, camiones y puntos son la foto actual: no usan período.
  final bool usaPeriodo;
  final List<String> columnas;
  final List<String> ordenables;
  final List<FiltroReporte> filtros;
}

List<String> _textos(Object? valor) =>
    (valor as List<dynamic>? ?? const <dynamic>[])
        .map((Object? e) => '$e')
        .toList();

/// Vista previa de una tabla: sus primeras filas (`GET /reportes/{tabla}`,
/// primera página) y el total de filas con los filtros aplicados.
class VistaPreviaReporte {
  const VistaPreviaReporte({
    required this.columnas,
    required this.filas,
    required this.total,
  });

  factory VistaPreviaReporte.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    final total = meta['total'];
    final filas = (data['filas'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<List<dynamic>>()
        .map((List<dynamic> f) => List<Object?>.from(f))
        .toList();
    return VistaPreviaReporte(
      columnas: _textos(data['columnas']),
      filas: filas,
      total: total is num ? total.toInt() : filas.length,
    );
  }

  final List<String> columnas;
  final List<List<Object?>> filas;
  final int total;

  /// Hay más filas que las de la vista previa.
  bool get incompleta => total > filas.length;
}

/// Lo que el administrador eligió: tabla, período, filtros y orden.
class ConsultaReporte {
  const ConsultaReporte({
    required this.tabla,
    required this.desde,
    required this.hasta,
    this.filtros = const <String, String>{},
    this.orden,
    this.descendente = false,
  });

  /// Filas que se muestran en pantalla; la tabla completa se descarga.
  static const int filasDeVistaPrevia = 20;

  final TablaReporte tabla;
  final DateTime desde;
  final DateTime hasta;

  /// Clave del filtro → valor elegido. Solo los que tienen valor.
  final Map<String, String> filtros;
  final String? orden;
  final bool descendente;

  /// Cambia de tabla: se pierden filtros y orden, no el período.
  ConsultaReporte conTabla(TablaReporte nueva) =>
      ConsultaReporte(tabla: nueva, desde: desde, hasta: hasta);

  ConsultaReporte conPeriodo(DateTime nuevoDesde, DateTime nuevoHasta) =>
      _copia(desde: nuevoDesde, hasta: nuevoHasta);

  /// Un valor vacío quita el filtro.
  ConsultaReporte conFiltro(String clave, String? valor) {
    final nuevos = Map<String, String>.of(filtros);
    if (valor == null || valor.trim().isEmpty) {
      nuevos.remove(clave);
    } else {
      nuevos[clave] = valor.trim();
    }
    return _copia(filtros: nuevos);
  }

  ConsultaReporte sinFiltros() => _copia(filtros: const <String, String>{});

  /// Ordena por [columna]; si ya era el orden, invierte el sentido.
  ConsultaReporte ordenarPor(String columna) =>
      _copia(orden: columna, descendente: orden == columna && !descendente);

  ConsultaReporte _copia({
    DateTime? desde,
    DateTime? hasta,
    Map<String, String>? filtros,
    String? orden,
    bool? descendente,
  }) => ConsultaReporte(
    tabla: tabla,
    desde: desde ?? this.desde,
    hasta: hasta ?? this.hasta,
    filtros: filtros ?? this.filtros,
    orden: orden ?? this.orden,
    descendente: descendente ?? this.descendente,
  );

  /// Período, filtros y orden: lo mismo para ver y para exportar.
  Map<String, String> get parametros => <String, String>{
    if (tabla.usaPeriodo) ...<String, String>{
      'fecha_inicio': fechaApi(desde),
      'fecha_fin': fechaApi(hasta),
    },
    for (final MapEntry<String, String> f in filtros.entries)
      'filtros[${f.key}]': f.value,
    'orden': ?orden,
    if (orden != null) 'direccion': descendente ? 'desc' : 'asc',
  };

  String get consultaDeVistaPrevia => Uri(
    queryParameters: <String, String>{
      ...parametros,
      'pagina': '1',
      'por_pagina': '$filasDeVistaPrevia',
    },
  ).query;

  @override
  bool operator ==(Object other) =>
      other is ConsultaReporte &&
      other.tabla.clave == tabla.clave &&
      other.consultaDeVistaPrevia == consultaDeVistaPrevia;

  @override
  int get hashCode => Object.hash(tabla.clave, consultaDeVistaPrevia);
}

/// Texto de una celda: fechas en la zona local, booleanos como Sí o No,
/// números con coma decimal y valores internos legibles. Las celdas vacías
/// muestran un guion.
String textoCeldaReporte(Object? valor) {
  if (valor == null || valor == '') {
    return '—';
  }
  if (valor is bool) {
    return valor ? 'Sí' : 'No';
  }
  if (valor is num) {
    return valor is int || valor == valor.roundToDouble()
        ? '${valor.toInt()}'
        : '$valor'.replaceAll('.', ',');
  }
  final texto = '$valor';
  final instante = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$');
  if (instante.hasMatch(texto)) {
    final local = DateTime.parse(texto).toLocal();
    return '${_dosDigitos(local.day)}-${_dosDigitos(local.month)}-${local.year} '
        '${_dosDigitos(local.hour)}:${_dosDigitos(local.minute)}';
  }
  final dia = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(texto);
  if (dia != null) {
    return '${dia.group(3)}-${dia.group(2)}-${dia.group(1)}';
  }
  // Valores internos de la base (`verificada`, `sensor_iot`, `en_ruta`):
  // con mayúscula inicial y espacios.
  if (RegExp(r'^[a-z]+(_[a-z0-9]+)*$').hasMatch(texto)) {
    final legible = texto.replaceAll('_', ' ');
    return '${legible[0].toUpperCase()}${legible.substring(1)}';
  }
  return texto;
}

String _dosDigitos(int n) => n.toString().padLeft(2, '0');
