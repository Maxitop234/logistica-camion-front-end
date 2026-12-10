import '../../camiones/domain/camion.dart';
import '../../licencia/domain/licencia_chofer.dart';
import 'avatar_config.dart';

/// Chofer tal como lo devuelve `/api/v1/choferes`.
class Chofer {
  const Chofer({
    required this.id,
    required this.email,
    required this.isActive,
    required this.nombre,
    this.licenciaClase,
    required this.disponible,
    this.telefono,
    this.debeCambiarPassword = false,
    this.camionId,
    this.camionPatente,
    this.motivoDesactivacion,
    this.desactivadoEn,
    this.anonimizado = false,
    this.licencia = const LicenciaChofer.pendienteSinArchivo(),
    this.avatar = AvatarConfig.predeterminado,
    this.rutaActiva,
  });

  factory Chofer.fromJson(Map<String, dynamic> json) {
    final camion = json['camion_actual'] as Map<String, dynamic>?;
    final licenciaJson = json['licencia'] as Map<String, dynamic>?;
    final avatarJson = json['avatar'] as Map<String, dynamic>?;
    final desactivadoRaw = json['desactivado_en'];
    return Chofer(
      id: json['id'] as int,
      email: json['email'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      nombre: json['nombre'] as String,
      telefono: json['telefono'] as String?,
      debeCambiarPassword: json['debe_cambiar_password'] as bool? ?? false,
      licenciaClase: json['licencia_clase'] as String?,
      disponible: json['disponible'] as bool,
      camionId: camion?['id'] as int?,
      camionPatente: camion?['patente'] as String?,
      motivoDesactivacion: json['motivo_desactivacion'] as String?,
      desactivadoEn: desactivadoRaw is String && desactivadoRaw.isNotEmpty
          ? DateTime.tryParse(desactivadoRaw)
          : null,
      licencia: licenciaJson == null
          ? const LicenciaChofer.pendienteSinArchivo()
          : LicenciaChofer.fromJson(licenciaJson),
      avatar: AvatarConfig.fromJson(avatarJson),
      anonimizado: json['anonimizado_en'] is String,
      rutaActiva: RutaQueOcupa.fromJson(json['ruta_activa']),
    );
  }

  final int id;
  final String email;
  final bool isActive;
  final String nombre;
  final String? telefono;

  /// `null` mientras no se conozca («Pendiente»).
  final String? licenciaClase;
  final bool disponible;

  /// Su contraseña es temporal: debe cambiarla al ingresar.
  final bool debeCambiarPassword;

  /// Camión que tiene asignado (null si está libre).
  final int? camionId;
  final String? camionPatente;
  final String? motivoDesactivacion;
  final DateTime? desactivadoEn;

  /// Sus datos personales fueron suprimidos (Ley 21.719); ya no se edita.
  final bool anonimizado;
  final LicenciaChofer licencia;
  final AvatarConfig avatar;

  /// Ruta planificada o en curso que lo ocupa (null si está libre).
  final RutaQueOcupa? rutaActiva;

  String get claseEtiqueta => licenciaClase ?? 'Pendiente';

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
