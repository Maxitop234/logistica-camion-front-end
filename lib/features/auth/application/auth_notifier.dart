import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../choferes/domain/avatar_config.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';

const String _tokenKey = 'auth_token';
const String _roleKey = 'auth_role';
const String _emailKey = 'auth_email';
const String _nombreKey = 'auth_nombre';
const String _isActiveKey = 'auth_is_active';
const String _avatarKey = 'auth_avatar';
const String _userIdKey = 'auth_user_id';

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
    final userId = prefs.getInt(_userIdKey);
    if (userId == null) {
      // Sesión guardada antes de persistir el id: se completa en segundo plano.
      Future<void>.microtask(_completarUserId);
    }
    return AuthSession(
      token: token,
      role: role,
      email: email,
      nombre: prefs.getString(_nombreKey),
      isActive: prefs.getBool(_isActiveKey) ?? true,
      avatar: AvatarConfig.fromEncoded(prefs.getString(_avatarKey)),
      userId: userId,
    );
  }

  Future<void> _completarUserId() async {
    final actual = state;
    if (actual == null || actual.userId != null) {
      return;
    }
    final id = await ref.read(authRepositoryProvider).idDeUsuario(actual.token);
    if (id == null || !ref.mounted || state?.token != actual.token) {
      return;
    }
    await ref.read(sharedPreferencesProvider).setInt(_userIdKey, id);
    state = state!.copyWith(userId: id);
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
    await prefs.setBool(_isActiveKey, session.isActive);
    await prefs.setString(_avatarKey, session.avatar.toEncoded());
    if (session.userId != null) {
      await prefs.setInt(_userIdKey, session.userId!);
    }
    if (session.nombre != null) {
      await prefs.setString(_nombreKey, session.nombre!);
    }
    state = session;
  }

  /// Actualiza el estado activo de la sesión vigente (p. ej. tras reactivación).
  Future<void> actualizarEstadoActivo(bool isActive) async {
    final actual = state;
    if (actual == null || actual.isActive == isActive) {
      return;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_isActiveKey, isActive);
    state = actual.copyWith(isActive: isActive);
  }

  /// Actualiza el avatar de la sesión vigente y lo persiste localmente.
  Future<void> actualizarAvatar(AvatarConfig avatar) async {
    final actual = state;
    if (actual == null) {
      return;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_avatarKey, avatar.toEncoded());
    state = actual.copyWith(avatar: avatar);
  }

  /// Cierra la sesión local y revoca el token en el backend si hay red.
  Future<void> logout() async {
    final session = state;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_nombreKey);
    await prefs.remove(_isActiveKey);
    await prefs.remove(_avatarKey);
    await prefs.remove(_userIdKey);
    state = null;
    // La ruta guardada es de quien cerró sesión: otro chofer en el mismo
    // teléfono no debe verla sin señal. La cola pendiente se conserva.
    await ref.read(appDatabaseProvider).borrarRutas();
    if (session != null) {
      await ref.read(authRepositoryProvider).logout(session.token);
    }
  }
}
