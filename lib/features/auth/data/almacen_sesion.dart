import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clave del token en el almacenamiento seguro.
const String claveTokenSeguro = 'auth_token';

/// Clave que usaban las versiones ≤ 1.2.0 en SharedPreferences (texto plano).
const String claveTokenAntigua = 'auth_token';

/// Almacén de pares clave-valor cifrado por la plataforma (Keystore en
/// Android, Keychain en iOS, WebCrypto en web). Las pruebas lo reemplazan por
/// [AlmacenSeguroMemoria].
abstract interface class AlmacenSeguro {
  Future<String?> leer(String clave);
  Future<void> escribir(String clave, String valor);
  Future<void> borrar(String clave);
}

/// Implementación real sobre `flutter_secure_storage`.
class AlmacenSeguroPlataforma implements AlmacenSeguro {
  const AlmacenSeguroPlataforma([this._almacen = const FlutterSecureStorage()]);

  final FlutterSecureStorage _almacen;

  @override
  Future<String?> leer(String clave) => _almacen.read(key: clave);

  @override
  Future<void> escribir(String clave, String valor) =>
      _almacen.write(key: clave, value: valor);

  @override
  Future<void> borrar(String clave) => _almacen.delete(key: clave);
}

/// Almacén en memoria para pruebas.
class AlmacenSeguroMemoria implements AlmacenSeguro {
  AlmacenSeguroMemoria([Map<String, String>? inicial])
    : datos = <String, String>{...?inicial};

  final Map<String, String> datos;

  @override
  Future<String?> leer(String clave) async => datos[clave];

  @override
  Future<void> escribir(String clave, String valor) async =>
      datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async => datos.remove(clave);
}

/// Token de sesión guardado en almacenamiento seguro y copiado en memoria.
///
/// El almacenamiento seguro es asíncrono y la sesión se necesita en el primer
/// cuadro; por eso [cargar] se espera en `main()` antes de `runApp` y el
/// resto de la app lee [token] de forma síncrona.
class AlmacenSesion {
  AlmacenSesion._(this._almacen, this._token);

  final AlmacenSeguro _almacen;
  String? _token;

  /// Token vigente, o `null` si no hay sesión.
  String? get token => _token;

  /// Carga el token y migra el de SharedPreferences si todavía está ahí.
  ///
  /// Migración sin cerrar sesiones: copia al almacén seguro, comprueba que se
  /// lee igual y recién entonces borra el original. Si el almacén seguro
  /// falla, el token antiguo se conserva (y se usa en esta ejecución) para
  /// reintentar en el próximo inicio.
  static Future<AlmacenSesion> cargar({
    required AlmacenSeguro almacen,
    required SharedPreferences prefs,
  }) async {
    String? seguro;
    try {
      seguro = await almacen.leer(claveTokenSeguro);
    } on Object catch (error) {
      // Llave inválida (p. ej. datos restaurados en otro teléfono): sin
      // sesión, el usuario inicia de nuevo.
      debugPrint('Almacén seguro ilegible: ${error.runtimeType}');
      await _borrarSinFallar(almacen);
    }
    final antiguo = prefs.getString(claveTokenAntigua);
    if (seguro != null && seguro.isNotEmpty) {
      if (antiguo != null) {
        await prefs.remove(claveTokenAntigua);
      }
      return AlmacenSesion._(almacen, seguro);
    }
    if (antiguo == null || antiguo.isEmpty) {
      return AlmacenSesion._(almacen, null);
    }
    try {
      await almacen.escribir(claveTokenSeguro, antiguo);
      if (await almacen.leer(claveTokenSeguro) == antiguo) {
        await prefs.remove(claveTokenAntigua);
      }
    } on Object catch (error) {
      debugPrint('No se pudo migrar el token: ${error.runtimeType}');
    }
    return AlmacenSesion._(almacen, antiguo);
  }

  /// Guarda el token. Si el almacén seguro falla, la sesión vive solo en
  /// memoria (se pierde al cerrar la app) y nunca se escribe en texto plano.
  Future<void> guardarToken(String token) async {
    _token = token;
    try {
      await _almacen.escribir(claveTokenSeguro, token);
    } on Object catch (error) {
      debugPrint('No se pudo guardar el token: ${error.runtimeType}');
    }
  }

  /// Borra el token de la memoria y del almacén seguro.
  Future<void> borrarToken() async {
    _token = null;
    await _borrarSinFallar(_almacen);
  }

  static Future<void> _borrarSinFallar(AlmacenSeguro almacen) async {
    try {
      await almacen.borrar(claveTokenSeguro);
    } on Object catch (error) {
      debugPrint('No se pudo borrar el token: ${error.runtimeType}');
    }
  }
}
