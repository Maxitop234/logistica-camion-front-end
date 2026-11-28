/// Tipos de combustible que acepta el backend, con su etiqueta.
const Map<String, String> tiposCombustible = <String, String>{
  'diesel': 'Diésel',
  'gasolina_93': 'Gasolina 93',
  'gasolina_95': 'Gasolina 95',
  'gasolina_97': 'Gasolina 97',
};

/// Litros que se obtienen con [monto] pesos a [precioLitro]; `null` si falta
/// algún dato.
double? litrosCargados(num? monto, num? precioLitro) =>
    monto == null || precioLitro == null || monto <= 0 || precioLitro <= 0
    ? null
    : monto / precioLitro;

/// Carga tal como la devuelve `/camiones/{id}/cargas-combustible`.
class CargaCombustible {
  const CargaCombustible({
    required this.id,
    required this.tipoEtiqueta,
    required this.precioLitro,
    required this.monto,
    required this.litros,
    required this.cargadaEn,
    this.chofer,
  });

  factory CargaCombustible.fromJson(Map<String, dynamic> json) =>
      CargaCombustible(
        id: json['id'] as int,
        tipoEtiqueta: json['tipo_etiqueta'] as String? ?? '',
        precioLitro: (json['precio_litro'] as num).toDouble(),
        monto: (json['monto'] as num).toInt(),
        litros: (json['litros'] as num).toDouble(),
        cargadaEn: DateTime.parse(json['cargada_en'] as String),
        chofer: (json['chofer'] as Map<String, dynamic>?)?['nombre'] as String?,
      );

  final int id;
  final String tipoEtiqueta;
  final double precioLitro;
  final int monto;
  final double litros;
  final DateTime cargadaEn;
  final String? chofer;
}
