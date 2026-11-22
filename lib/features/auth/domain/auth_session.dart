import '../../choferes/domain/avatar_config.dart';

/// Roles que la aplicación sabe mostrar.
enum UserRole {
  administrador,
  chofer;

  static UserRole? fromApi(String? value) {
    for (final UserRole role in UserRole.values) {
      if (role.name == value) {
        return role;
      }
    }
    return null;
  }
}

/// Sesión autenticada: token Bearer de Sanctum, rol y datos para mostrar.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.role,
    required this.email,
    this.nombre,
    this.isActive = true,
    this.avatar = AvatarConfig.predeterminado,
    this.userId,
  });

  final String token;
  final UserRole role;
  final String email;
  final String? nombre;
  final bool isActive;
  final AvatarConfig avatar;

  /// Id del usuario en el backend; distingue de quién es cada elemento de la
  /// cola offline. Null en sesiones guardadas antes de que se persistiera.
  final int? userId;

  AuthSession copyWith({bool? isActive, AvatarConfig? avatar, int? userId}) =>
      AuthSession(
        token: token,
        role: role,
        email: email,
        nombre: nombre,
        isActive: isActive ?? this.isActive,
        avatar: avatar ?? this.avatar,
        userId: userId ?? this.userId,
      );
}

/// Error de autenticación con un mensaje apto para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
