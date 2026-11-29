/// Configuración de entorno. Se sobreescribe con
/// `--dart-define=API_BASE_URL=http://10.0.2.2` (emulador Android).
class AppConfig {
  const AppConfig._();

  /// URL base del backend Laravel (sin barra final ni `/api/v1`).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost',
  );

  /// Servidor OSRM para la navegación del chofer (el público es solo para
  /// pruebas y demostración; en producción conviene uno propio).
  static const String osrmBaseUrl = String.fromEnvironment(
    'OSRM_BASE_URL',
    defaultValue: 'https://router.project-osrm.org',
  );

  /// Versión `X.Y.Z` del APK (la pasa `scripts/compilar-apk.sh`). Vacía en las
  /// demás compilaciones, que así no consultan versiones nuevas.
  static const String appVersion = String.fromEnvironment('APP_VERSION');

  /// Número de compilación del APK (lo pasa el mismo script).
  static const String appBuild = String.fromEnvironment('APP_BUILD');

  /// Prefijo versionado de la API.
  static const String apiPrefix = '/api/v1';

  /// Modo demostración (por defecto `false` para el ambiente de la empresa).
  /// Solo habilita controles de simulación GPS en escritorio cuando se compila
  /// explícitamente con `--dart-define=APP_DEMO_MODE=true`.
  static const bool demoMode = bool.fromEnvironment(
    'APP_DEMO_MODE',
    defaultValue: false,
  );
}
