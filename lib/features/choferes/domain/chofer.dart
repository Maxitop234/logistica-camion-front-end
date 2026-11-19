import '../../licencia/domain/licencia_chofer.dart';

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
    this.camionId,
    this.camionPatente,
    this.licencia = const LicenciaChofer.pendienteSinArchivo(),
  });

  factory Chofer.fromJson(Map<String, dynamic> json) {
    final camion = json['camion_actual'] as Map<String, dynamic>?;
    final licenciaJson = json['licencia'] as Map<String, dynamic>?;
    return Chofer(
      id: json['id'] as int,
      email: json['email'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      licenciaClase: json['licencia_clase'] as String,
      disponible: json['disponible'] as bool,
      camionId: camion?['id'] as int?,
      camionPatente: camion?['patente'] as String?,
      licencia: licenciaJson == null
          ? const LicenciaChofer.pendienteSinArchivo()
          : LicenciaChofer.fromJson(licenciaJson),
    );
  }

  final int id;
  final String email;
  final bool isActive;
  final String nombre;
  final String? telefono;
  final String licenciaClase;
  final bool disponible;

  /// Camión que tiene asignado (null si está libre).
  final int? camionId;
  final String? camionPatente;
  final LicenciaChofer licencia;

  /// `true` si puede asignarse al camión [camionIdEditado]: no tiene camión o
  /// ya es el chofer de ese mismo camión.
  bool asignableA(int? camionIdEditado) =>
      camionId == null || camionId == camionIdEditado;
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
