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
    required this.estadoOperativo,
    this.choferId,
    this.choferNombre,
  });

  factory Camion.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer_actual'] as Map<String, dynamic>?;
    return Camion(
      id: json['id'] as int,
      patente: json['patente'] as String,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: json['anio'] as int,
      capacidadKg: double.parse(json['capacidad_kg'].toString()),
      estadoOperativo: json['estado_operativo'] as String,
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
    );
  }

  final int id;
  final String patente;
  final String marca;
  final String modelo;
  final int anio;
  final double capacidadKg;
  final String estadoOperativo;
  final int? choferId;
  final String? choferNombre;
}
