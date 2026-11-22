import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/application/auth_notifier.dart';
import '../config/app_config.dart';
import '../providers.dart';

/// Error de la API con un mensaje apto para mostrar al usuario.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Archivo binario recibido del backend.
class ArchivoDescargado {
  const ArchivoDescargado({
    required this.bytes,
    required this.tipo,
    this.nombre,
  });

  final List<int> bytes;
  final String tipo;

  /// Nombre sugerido por `Content-Disposition` (si viene).
  final String? nombre;
}

/// Tiempo máximo de espera de una petición. Sin señal real la conexión puede
/// quedar colgada sin error y la pantalla (o la cola offline) esperaría siempre.
const Duration tiempoLimitePeticion = Duration(seconds: 30);

/// Cliente JSON autenticado con el token Bearer de la sesión activa.
class ApiClient {
  const ApiClient({
    required this.client,
    required this.token,
    required this.onUnauthorized,
  });

  final http.Client client;
  final String? Function() token;
  final void Function() onUnauthorized;

  /// Envía la petición y devuelve el JSON decodificado (`null` si no hay cuerpo).
  Future<Object?> send(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final response = await _enviar(method, path, body: body);
    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  /// Sube un archivo mediante `multipart/form-data` desde bytes en memoria
  /// (compatible con Web, Linux y móvil) y devuelve el JSON decodificado.
  Future<Object?> uploadFile(
    String path, {
    required String field,
    required String filename,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}$path'),
    );
    request.headers['Accept'] = 'application/json';
    final bearer = token();
    if (bearer != null) {
      request.headers['Authorization'] = 'Bearer $bearer';
    }
    request.files.add(
      http.MultipartFile.fromBytes(field, bytes, filename: filename),
    );
    final response = await _ejecutar(request);
    return response.body.isEmpty ? null : jsonDecode(response.body);
  }

  /// Descarga un archivo binario (p. ej. un reporte PDF o CSV).
  Future<ArchivoDescargado> download(String path) async {
    final response = await _enviar('GET', path, accept: '*/*');
    final disposicion = response.headers['content-disposition'] ?? '';
    final nombre = RegExp(r'filename="?([^";]+)"?')
        .firstMatch(disposicion)
        ?.group(1);
    return ArchivoDescargado(
      bytes: response.bodyBytes,
      nombre: nombre,
      tipo: response.headers['content-type'] ?? 'application/octet-stream',
    );
  }

  Future<http.Response> _enviar(
    String method,
    String path, {
    Map<String, Object?>? body,
    String accept = 'application/json',
  }) async {
    final request = http.Request(
      method,
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}$path'),
    );
    request.headers['Accept'] = accept;
    final bearer = token();
    if (bearer != null) {
      request.headers['Authorization'] = 'Bearer $bearer';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    return _ejecutar(request);
  }

  Future<http.Response> _ejecutar(http.BaseRequest request) async {
    final http.Response response;
    try {
      response = await (() async => http.Response.fromStream(
        await client.send(request),
      ))().timeout(tiempoLimitePeticion);
    } on http.ClientException {
      throw const ApiException('Sin conexión con el servidor.');
    } on TimeoutException {
      throw const ApiException('El servidor no responde. Revisa tu conexión.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    if (response.statusCode == 401) {
      onUnauthorized();
      throw const ApiException('La sesión expiró.', statusCode: 401);
    }
    Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      decoded = null;
    }
    throw ApiException(
      _messageFrom(decoded, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  String _messageFrom(Object? decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final errors = decoded['errors'];
      if (errors is Map<String, dynamic> && errors.isNotEmpty) {
        return errors.values
            .expand((Object? v) => v is List ? v : <Object?>[v])
            .join('\n');
      }
      final message = decoded['message'];
      if (message is String) {
        return message;
      }
    }
    return 'Error del servidor ($statusCode).';
  }
}

final apiClientProvider = Provider<ApiClient>(
  (Ref ref) => ApiClient(
    client: ref.watch(httpClientProvider),
    token: () => ref.read(authProvider)?.token,
    onUnauthorized: () => ref.read(authProvider.notifier).logout(vencida: true),
  ),
);
