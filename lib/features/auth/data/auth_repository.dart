import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/api/api_client.dart' show mensajeErrorGeneral;

import '../../../core/config/app_config.dart';
import '../../choferes/domain/avatar_config.dart';
import '../domain/auth_session.dart';

/// Acceso a `/api/v1/auth/*` del backend.
class AuthRepository {
  const AuthRepository(this._client);

  final http.Client _client;

  Uri _uri(String path) =>
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}$path');

  static const Map<String, String> _cabeceras = <String, String>{
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  /// Inicia sesión; lanza [AuthException] con un mensaje legible si falla.
  /// Devuelve [LoginPideDosPasos] si la cuenta exige el código de dos pasos.
  Future<ResultadoLogin> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final http.Response response;
    try {
      response = await _client.post(
        _uri('/auth/login'),
        headers: const <String, String>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(<String, String>{
          'email': email,
          'password': password,
          'device_name': deviceName,
        }),
      );
    } on http.ClientException {
      throw const AuthException('Sin conexión con el servidor.');
    }

    switch (response.statusCode) {
      case 200:
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json['requiere_dos_pasos'] == true) {
          return LoginPideDosPasos(
            DesafioDosPasos(
              desafio: json['desafio'] as String,
              deviceName: deviceName,
            ),
          );
        }
        return LoginConSesion(_parseSession(response.body));
      case 401:
        throw const AuthException('Correo o contraseña incorrectos.');
      case 403:
        throw const AuthException('La cuenta está desactivada.');
      case 422:
        throw const AuthException('Revisa el correo y la contraseña.');
      case 429:
        throw const AuthException(
          'Demasiados intentos. Espera un minuto e intenta de nuevo.',
        );
      default:
        throw const AuthException(mensajeErrorGeneral);
    }
  }

  /// Segundo paso del login con el código de la app o uno de recuperación.
  Future<AuthSession> completarDosPasos({
    required DesafioDosPasos desafio,
    String? codigo,
    String? codigoRecuperacion,
  }) async {
    final http.Response response;
    try {
      response = await _client.post(
        _uri('/auth/dos-pasos/desafio'),
        headers: _cabeceras,
        body: jsonEncode(<String, String>{
          'desafio': desafio.desafio,
          'codigo': ?codigo,
          'codigo_recuperacion': ?codigoRecuperacion,
        }),
      );
    } on http.ClientException {
      throw const AuthException('Sin conexión con el servidor.');
    }
    switch (response.statusCode) {
      case 200:
        return _parseSession(response.body);
      case 401:
        final mensaje = _mensaje(response.body);
        throw AuthException(
          mensaje == null || mensaje == 'Código inválido.'
              ? 'El código no es correcto.'
              : mensaje,
          reiniciar: mensaje != null && mensaje != 'Código inválido.',
        );
      case 429:
        throw const AuthException(
          'Demasiados intentos. Espera un minuto e intenta de nuevo.',
        );
      default:
        throw const AuthException(mensajeErrorGeneral);
    }
  }

  /// Qué ofrece el servidor antes de iniciar sesión; ante cualquier fallo
  /// devuelve las opciones mínimas (nada opcional se muestra).
  Future<OpcionesAuth> opciones() async {
    try {
      final response = await _client
          .get(_uri('/auth/opciones'), headers: _cabeceras)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        return const OpcionesAuth();
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return OpcionesAuth(
        modoDemo: json['modo_demo'] == true,
        recuperacionPorCorreo: json['recuperacion_por_correo'] == true,
      );
    } on Object {
      return const OpcionesAuth();
    }
  }

  /// Pide el enlace de recuperación; la respuesta es siempre neutra.
  Future<String> solicitarRecuperacion(String email) async {
    try {
      final response = await _client.post(
        _uri('/auth/recuperacion/solicitar'),
        headers: _cabeceras,
        body: jsonEncode(<String, String>{'email': email}),
      );
      if (response.statusCode == 429) {
        throw const AuthException('Demasiados intentos. Espera un minuto.');
      }
      if (response.statusCode != 200) {
        throw const AuthException('No se pudo enviar la solicitud.');
      }
      return _mensaje(response.body) ??
          'Si el correo corresponde a un administrador, enviamos un enlace.';
    } on http.ClientException {
      throw const AuthException('Sin conexión con el servidor.');
    }
  }

  /// Fija la contraseña nueva con el enlace recibido por correo.
  Future<void> restablecerConEnlace({
    required String email,
    required String token,
    required String password,
    required String confirmacion,
  }) async {
    try {
      final response = await _client.post(
        _uri('/auth/recuperacion/restablecer'),
        headers: _cabeceras,
        body: jsonEncode(<String, String>{
          'email': email,
          'token': token,
          'password': password,
          'password_confirmation': confirmacion,
        }),
      );
      if (response.statusCode == 200) {
        return;
      }
      if (response.statusCode == 429) {
        throw const AuthException('Demasiados intentos. Espera un minuto.');
      }
      throw AuthException(
        _primerError(response.body) ?? 'El enlace no es válido o venció.',
      );
    } on http.ClientException {
      throw const AuthException('Sin conexión con el servidor.');
    }
  }

  String? _mensaje(String body) {
    try {
      final json = jsonDecode(body);
      return json is Map<String, dynamic> ? json['message'] as String? : null;
    } on FormatException {
      return null;
    }
  }

  String? _primerError(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic>) {
        final errores = json['errors'];
        if (errores is Map<String, dynamic> && errores.isNotEmpty) {
          final primero = errores.values.first;
          return primero is List
              ? primero.first.toString()
              : primero.toString();
        }
        return json['message'] as String?;
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  /// Revoca el token en el backend; los fallos de red se ignoran.
  Future<void> logout(String token) async {
    try {
      await _client.post(
        _uri('/auth/logout'),
        headers: <String, String>{
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } on http.ClientException {
      return;
    }
  }

  /// `aviso_privacidad.pendiente` del usuario; `false` si el backend no lo envía.
  static bool avisoPrivacidadPendiente(Map<String, dynamic> user) {
    final aviso = user['aviso_privacidad'];
    return aviso is Map<String, dynamic> && aviso['pendiente'] == true;
  }

  /// Id, nombre y aviso pendiente del dueño del [token] (`GET /auth/me`); null
  /// si no se pudo consultar (sin red, token inválido o respuesta inesperada).
  Future<({int? id, String? nombre, bool avisoPendiente})?> datosDeUsuario(
    String token,
  ) async {
    try {
      final response = await _client.get(
        _uri('/auth/me'),
        headers: <String, String>{
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200) {
        return null;
      }
      final json = jsonDecode(response.body);
      final data = json is Map<String, dynamic> ? (json['data'] ?? json) : null;
      if (data is! Map<String, dynamic>) {
        return null;
      }
      final perfil = data['perfil'];
      final nombre = perfil is Map<String, dynamic> ? perfil['nombre'] : null;
      return (
        id: (data['id'] as num?)?.toInt(),
        nombre: nombre is String && nombre.trim().isNotEmpty ? nombre : null,
        avisoPendiente: avisoPrivacidadPendiente(data),
      );
    } on http.ClientException {
      return null;
    } on FormatException {
      return null;
    }
  }

  AuthSession _parseSession(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final role = UserRole.fromApi(json['role'] as String?);
    if (role == null) {
      throw const AuthException(
        'Tu rol no tiene una vista disponible en esta aplicación.',
      );
    }
    final user = json['user'] as Map<String, dynamic>;
    final perfil = user['perfil'] as Map<String, dynamic>?;
    final avatarJson = perfil?['avatar'] as Map<String, dynamic>?;
    return AuthSession(
      token: json['token'] as String,
      role: role,
      email: user['email'] as String,
      nombre: perfil?['nombre'] as String?,
      isActive: (user['is_active'] as bool?) ?? true,
      avatar: AvatarConfig.fromJson(avatarJson),
      userId: (user['id'] as num?)?.toInt(),
      debeCambiarPassword: (user['debe_cambiar_password'] as bool?) ?? false,
      cuentaProtegida: (user['cuenta_protegida'] as bool?) ?? false,
      dosPasosActivo: (user['dos_pasos_activo'] as bool?) ?? false,
      avisoPrivacidadPendiente: avisoPrivacidadPendiente(user),
    );
  }
}
