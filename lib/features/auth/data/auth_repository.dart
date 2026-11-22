import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../choferes/domain/avatar_config.dart';
import '../domain/auth_session.dart';

/// Acceso a `/api/v1/auth/*` del backend.
class AuthRepository {
  const AuthRepository(this._client);

  final http.Client _client;

  Uri _uri(String path) =>
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}$path');

  /// Inicia sesión; lanza [AuthException] con un mensaje legible si falla.
  Future<AuthSession> login({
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
        return _parseSession(response.body);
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
        throw AuthException('Error del servidor (${response.statusCode}).');
    }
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

  /// Id del usuario dueño del [token] (`GET /auth/me`); null si no se pudo
  /// consultar (sin red, token inválido o respuesta inesperada).
  Future<int?> idDeUsuario(String token) async {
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
      return data is Map<String, dynamic>
          ? (data['id'] as num?)?.toInt()
          : null;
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
    );
  }
}
