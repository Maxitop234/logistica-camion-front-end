import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Instancia de [SharedPreferences]; se inyecta en `main()` con `overrideWithValue`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) =>
      throw UnimplementedError('sharedPreferencesProvider sin override'),
);

/// Cliente HTTP compartido; los tests lo reemplazan por un `MockClient`.
final httpClientProvider = Provider<http.Client>((Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});
