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
}
