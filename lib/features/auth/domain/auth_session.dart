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
    this.debeCambiarPassword = false,
    this.cuentaProtegida = false,
    this.dosPasosActivo = false,
    this.avisoPrivacidadPendiente = false,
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

  /// La cuenta debe cambiar su contraseña antes de usar la app.
  final bool debeCambiarPassword;

  /// Cuenta de demostración: no puede cambiar contraseña ni activar 2FA.
  final bool cuentaProtegida;

  /// El administrador tiene la verificación en dos pasos activa.
  final bool dosPasosActivo;

  /// Falta acusar recibo de la versión vigente del aviso de privacidad.
  final bool avisoPrivacidadPendiente;

  AuthSession copyWith({
    bool? isActive,
    AvatarConfig? avatar,
    int? userId,
    bool? debeCambiarPassword,
    bool? dosPasosActivo,
    String? nombre,
    bool? avisoPrivacidadPendiente,
  }) => AuthSession(
    token: token,
    role: role,
    email: email,
    nombre: nombre ?? this.nombre,
    isActive: isActive ?? this.isActive,
    avatar: avatar ?? this.avatar,
    userId: userId ?? this.userId,
    debeCambiarPassword: debeCambiarPassword ?? this.debeCambiarPassword,
    cuentaProtegida: cuentaProtegida,
    dosPasosActivo: dosPasosActivo ?? this.dosPasosActivo,
    avisoPrivacidadPendiente:
        avisoPrivacidadPendiente ?? this.avisoPrivacidadPendiente,
  );
}

/// Error de autenticación con un mensaje apto para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.message, {this.reiniciar = false});

  final String message;

  /// El paso de dos pasos expiró: hay que volver a ingresar la contraseña.
  final bool reiniciar;

  @override
  String toString() => message;
}

/// El login pide un segundo paso: código de la app autenticadora.
class DesafioDosPasos {
  const DesafioDosPasos({required this.desafio, required this.deviceName});

  final String desafio;
  final String deviceName;
}

/// Resultado del login: sesión lista o desafío de dos pasos pendiente.
sealed class ResultadoLogin {
  const ResultadoLogin();
}

class LoginConSesion extends ResultadoLogin {
  const LoginConSesion(this.session);

  final AuthSession session;
}

class LoginPideDosPasos extends ResultadoLogin {
  const LoginPideDosPasos(this.desafio);

  final DesafioDosPasos desafio;
}

/// Opciones públicas del servidor (qué ofrece el login).
class OpcionesAuth {
  const OpcionesAuth({
    this.modoDemo = false,
    this.recuperacionPorCorreo = false,
  });

  final bool modoDemo;
  final bool recuperacionPorCorreo;
}
