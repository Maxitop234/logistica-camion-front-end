import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../choferes/domain/avatar_config.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';

const String _roleKey = 'auth_role';
const String _emailKey = 'auth_email';
const String _nombreKey = 'auth_nombre';
const String _isActiveKey = 'auth_is_active';
const String _avatarKey = 'auth_avatar';
const String _userIdKey = 'auth_user_id';
const String _debeCambiarKey = 'auth_debe_cambiar_password';
const String _protegidaKey = 'auth_cuenta_protegida';
const String _dosPasosKey = 'auth_dos_pasos';
const String _avisoPrivacidadKey = 'auth_aviso_privacidad_pendiente';

final authRepositoryProvider = Provider<AuthRepository>(
  (Ref ref) => AuthRepository(ref.watch(httpClientProvider)),
);

/// Sesión actual (`null` si no hay sesión). El token vive en almacenamiento
/// seguro (`almacenSesionProvider`); el resto, en SharedPreferences.
final authProvider = NotifierProvider<AuthNotifier, AuthSession?>(
  AuthNotifier.new,
);

/// `true` si la última sesión terminó porque el token venció (el login lo
/// muestra como aviso). Se limpia al iniciar sesión de nuevo.
final sesionVencidaProvider = NotifierProvider<SesionVencidaNotifier, bool>(
  SesionVencidaNotifier.new,
);

class SesionVencidaNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void marcar({required bool vencida}) => state = vencida;
}

class AuthNotifier extends Notifier<AuthSession?> {
  @override
  AuthSession? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final token = ref.watch(almacenSesionProvider).token;
    final role = UserRole.fromApi(prefs.getString(_roleKey));
    final email = prefs.getString(_emailKey);
    if (token == null || role == null || email == null) {
      return null;
    }
    final userId = prefs.getInt(_userIdKey);
    // En segundo plano: completa el id de sesiones antiguas y trae el nombre
    // vigente del perfil (puede haber cambiado desde el último ingreso).
    Future<void>.microtask(_refrescarPerfil);
    return AuthSession(
      token: token,
      role: role,
      email: email,
      nombre: prefs.getString(_nombreKey),
      isActive: prefs.getBool(_isActiveKey) ?? true,
      avatar: AvatarConfig.fromEncoded(prefs.getString(_avatarKey)),
      userId: userId,
      debeCambiarPassword: prefs.getBool(_debeCambiarKey) ?? false,
      cuentaProtegida: prefs.getBool(_protegidaKey) ?? false,
      dosPasosActivo: prefs.getBool(_dosPasosKey) ?? false,
      avisoPrivacidadPendiente: prefs.getBool(_avisoPrivacidadKey) ?? false,
    );
  }

  Future<void> _refrescarPerfil() async {
    final actual = state;
    if (actual == null) {
      return;
    }
    final datos = await ref
        .read(authRepositoryProvider)
        .datosDeUsuario(actual.token);
    if (datos == null || !ref.mounted || state?.token != actual.token) {
      return;
    }
    final id = state!.userId ?? datos.id;
    final nombre = datos.nombre ?? state!.nombre;
    final avisoPendiente = datos.avisoPendiente;
    if (id == state!.userId &&
        nombre == state!.nombre &&
        avisoPendiente == state!.avisoPrivacidadPendiente) {
      return;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_avisoPrivacidadKey, avisoPendiente);
    if (id != null) {
      await prefs.setInt(_userIdKey, id);
    }
    if (nombre != null) {
      await prefs.setString(_nombreKey, nombre);
    }
    if (ref.mounted && state?.token == actual.token) {
      state = state!.copyWith(
        userId: id,
        nombre: nombre,
        avisoPrivacidadPendiente: avisoPendiente,
      );
    }
  }

  /// Inicia sesión y la guarda; lanza [AuthException] si falla. Devuelve el
  /// desafío si la cuenta exige el código de dos pasos (aún sin sesión).
  Future<DesafioDosPasos?> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    final resultado = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password, deviceName: deviceName);
    switch (resultado) {
      case LoginPideDosPasos(:final desafio):
        return desafio;
      case LoginConSesion(:final session):
        await _guardarSesion(session);
        return null;
    }
  }

  /// Completa el login con el código de dos pasos.
  Future<void> completarDosPasos(
    DesafioDosPasos desafio, {
    String? codigo,
    String? codigoRecuperacion,
  }) async {
    final session = await ref
        .read(authRepositoryProvider)
        .completarDosPasos(
          desafio: desafio,
          codigo: codigo,
          codigoRecuperacion: codigoRecuperacion,
        );
    await _guardarSesion(session);
  }

  Future<void> _guardarSesion(AuthSession session) async {
    ref.read(sesionVencidaProvider.notifier).marcar(vencida: false);
    final prefs = ref.read(sharedPreferencesProvider);
    await ref.read(almacenSesionProvider).guardarToken(session.token);
    await prefs.setString(_roleKey, session.role.name);
    await prefs.setString(_emailKey, session.email);
    await prefs.setBool(_isActiveKey, session.isActive);
    await prefs.setString(_avatarKey, session.avatar.toEncoded());
    await prefs.setBool(_debeCambiarKey, session.debeCambiarPassword);
    await prefs.setBool(_protegidaKey, session.cuentaProtegida);
    await prefs.setBool(_dosPasosKey, session.dosPasosActivo);
    await prefs.setBool(_avisoPrivacidadKey, session.avisoPrivacidadPendiente);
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

  /// Tras cambiar la contraseña obligatoria, deja entrar a la app.
  Future<void> passwordCambiada() async {
    final actual = state;
    if (actual == null) {
      return;
    }
    await ref.read(sharedPreferencesProvider).setBool(_debeCambiarKey, false);
    state = actual.copyWith(debeCambiarPassword: false);
  }

  /// Tras acusar recibo del aviso de privacidad, deja entrar a la app.
  Future<void> avisoPrivacidadAcusado() async {
    final actual = state;
    if (actual == null) {
      return;
    }
    await ref
        .read(sharedPreferencesProvider)
        .setBool(_avisoPrivacidadKey, false);
    state = actual.copyWith(avisoPrivacidadPendiente: false);
  }

  /// Refleja si la verificación en dos pasos quedó activa o no.
  Future<void> actualizarDosPasos({required bool activo}) async {
    final actual = state;
    if (actual == null) {
      return;
    }
    await ref.read(sharedPreferencesProvider).setBool(_dosPasosKey, activo);
    state = actual.copyWith(dosPasosActivo: activo);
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
  /// Con [vencida] el login explica que la sesión venció.
  Future<void> logout({bool vencida = false}) async {
    final session = state;
    if (vencida && session == null) {
      return;
    }
    ref.read(sesionVencidaProvider.notifier).marcar(vencida: vencida);
    final prefs = ref.read(sharedPreferencesProvider);
    await ref.read(almacenSesionProvider).borrarToken();
    await prefs.remove(_roleKey);
    await prefs.remove(_emailKey);
    await prefs.remove(_nombreKey);
    await prefs.remove(_isActiveKey);
    await prefs.remove(_avatarKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_debeCambiarKey);
    await prefs.remove(_protegidaKey);
    await prefs.remove(_dosPasosKey);
    state = null;
    // La ruta guardada es de quien cerró sesión: otro chofer en el mismo
    // teléfono no debe verla sin señal. La cola pendiente se conserva.
    await ref.read(appDatabaseProvider).borrarRutas();
    if (session != null) {
      await ref.read(authRepositoryProvider).logout(session.token);
    }
  }
}
