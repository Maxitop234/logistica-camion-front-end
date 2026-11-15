import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';

const String _tokenKey = 'auth_token';
const String _roleKey = 'auth_role';
const String _emailKey = 'auth_email';
const String _nombreKey = 'auth_nombre';

final authRepositoryProvider = Provider<AuthRepository>(
  (Ref ref) => AuthRepository(ref.watch(httpClientProvider)),
);

/// Sesión actual (`null` si no hay sesión), persistida en SharedPreferences.
final authProvider = NotifierProvider<AuthNotifier, AuthSession?>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final token = prefs.getString(_tokenKey);
    final role = UserRole.fromApi(prefs.getString(_roleKey));
    final email = prefs.getString(_emailKey);
    if (token == null || role == null || email == null) {
      return null;
    }
    return AuthSession(
      token: token,
      role: role,
      email: email,
      nombre: prefs.getString(_nombreKey),
    );
  }

  /// Inicia sesión y la guarda; lanza [AuthException] si falla.
  Future<void> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final session = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password, deviceName: deviceName);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_roleKey, session.role.name);
    await prefs.setString(_emailKey, session.email);
    if (session.nombre != null) {
      await prefs.setString(_nombreKey, session.nombre!);
    }
    state = session;
  }

  /// Cierra la sesión local y revoca el token en el backend si hay red.
  Future<void> logout() async {
    final session = state;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_nombreKey);
    state = null;
    if (session != null) {
      await ref.read(authRepositoryProvider).logout(session.token);
    }
  }
}
