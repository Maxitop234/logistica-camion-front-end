/// Chofer tal como lo devuelve `/api/v1/choferes`.
class Chofer {
  const Chofer({
    required this.id,
    required this.email,
    required this.isActive,
    required this.nombre,
    required this.licenciaClase,
    required this.disponible,
    this.telefono,
    this.camionPatente,
  });

  factory Chofer.fromJson(Map<String, dynamic> json) {
    final camion = json['camion_actual'] as Map<String, dynamic>?;
    return Chofer(
      id: json['id'] as int,
      email: json['email'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      licenciaClase: json['licencia_clase'] as String,
      disponible: json['disponible'] as bool,
      camionPatente: camion?['patente'] as String?,
    );
  }

  final int id;
  final String email;
  final bool isActive;
  final String nombre;
  final String? telefono;
  final String licenciaClase;
  final bool disponible;
  final String? camionPatente;
}

/// Clases de licencia aceptadas por el backend.
const List<String> licenciaClases = <String>[
  'A1',
  'A2',
  'A3',
  'A4',
  'A5',
  'B',
  'C',
  'D',
  'E',
  'F',
];
