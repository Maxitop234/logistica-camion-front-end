/// Administrador tal como lo devuelve `GET /administradores`.
class Administrador {
  const Administrador({
    required this.id,
    required this.userId,
    required this.nombre,
    required this.email,
    required this.isActive,
    required this.debeCambiarPassword,
    required this.dosPasosActivo,
    this.cargo,
  });

  factory Administrador.fromJson(Map<String, dynamic> json) => Administrador(
    id: (json['id'] as num).toInt(),
    userId: (json['user_id'] as num).toInt(),
    nombre: json['nombre'] as String? ?? '',
    cargo: json['cargo'] as String?,
    email: json['email'] as String? ?? '',
    isActive: json['is_active'] as bool? ?? true,
    debeCambiarPassword: json['debe_cambiar_password'] as bool? ?? false,
    dosPasosActivo: json['dos_pasos_activo'] as bool? ?? false,
  );

  final int id;
  final int userId;
  final String nombre;
  final String? cargo;
  final String email;
  final bool isActive;
  final bool debeCambiarPassword;
  final bool dosPasosActivo;
}
