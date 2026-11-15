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
  });

  final String token;
  final UserRole role;
  final String email;
  final String? nombre;
}

/// Error de autenticación con un mensaje apto para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
