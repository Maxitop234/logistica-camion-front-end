/// Estados operativos válidos de un camión y su etiqueta.
const Map<String, String> estadosOperativos = <String, String>{
  'disponible': 'Disponible',
  'en_ruta': 'En ruta',
  'mantenimiento': 'Mantenimiento',
  'inactivo': 'Inactivo',
};

/// Camión tal como lo devuelve `/api/v1/camiones`.
class Camion {
  const Camion({
    required this.id,
    required this.patente,
    required this.marca,
    required this.modelo,
    required this.anio,
    required this.capacidadKg,
    this.rendimientoKmL,
    this.costoArriendoDiario,
    required this.estadoOperativo,
    this.choferId,
    this.choferNombre,
    this.motivoDesactivacion,
    this.desactivadoEn,
  });

  factory Camion.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer_actual'] as Map<String, dynamic>?;
    final desactivadoRaw = json['desactivado_en'];
    return Camion(
      id: json['id'] as int,
      patente: json['patente'] as String,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: json['anio'] as int,
      capacidadKg: double.parse(json['capacidad_kg'].toString()),
      rendimientoKmL: json['rendimiento_km_l'] == null
          ? null
          : double.tryParse(json['rendimiento_km_l'].toString()),
      costoArriendoDiario: (json['costo_arriendo_diario'] as num?)?.toInt(),
      estadoOperativo: json['estado_operativo'] as String,
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
      motivoDesactivacion: json['motivo_desactivacion'] as String?,
      desactivadoEn: desactivadoRaw is String && desactivadoRaw.isNotEmpty
          ? DateTime.tryParse(desactivadoRaw)
          : null,
    );
  }

  final int id;
  final String patente;
  final String marca;
  final String modelo;
  final int anio;
  final double capacidadKg;
  final double? rendimientoKmL;
  final int? costoArriendoDiario;
  final String estadoOperativo;
  final int? choferId;
  final String? choferNombre;
  final String? motivoDesactivacion;
  final DateTime? desactivadoEn;
}
