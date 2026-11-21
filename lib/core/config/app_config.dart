/// Configuración de entorno. Se sobreescribe con
/// `--dart-define=API_BASE_URL=http://10.0.2.2` (emulador Android).
class AppConfig {
  const AppConfig._();

  /// URL base del backend Laravel (sin barra final ni `/api/v1`).
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost',
  );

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
