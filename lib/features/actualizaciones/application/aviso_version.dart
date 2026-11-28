import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers.dart';
import '../data/repositorio_versiones.dart';
import '../domain/version_publicada.dart';

/// Versión instalada, solo en el APK Android compilado con `APP_VERSION`;
/// `null` desactiva la consulta (web, escritorio, desarrollo y pruebas).
final versionInstaladaProvider = Provider<String?>(
  (Ref ref) =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          AppConfig.appVersion.isNotEmpty
      ? AppConfig.appVersion
      : null,
);

const String claveUltimaConsultaVersion = 'actualizacion_ultima_consulta';

typedef BuscarVersionNueva = Future<VersionPublicada?> Function();

/// Busca una versión posterior a la instalada, como máximo una vez cada 24 h.
/// Nunca lanza: sin internet o si GitHub falla devuelve `null`.
final buscarVersionNuevaProvider = Provider<BuscarVersionNueva>((Ref ref) {
  return () async {
    final instalada = ref.read(versionInstaladaProvider);
    if (instalada == null) {
      return null;
    }
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final ahora = DateTime.now().millisecondsSinceEpoch;
      final antes = prefs.getInt(claveUltimaConsultaVersion);
      if (antes != null &&
          (ahora - antes).abs() < const Duration(days: 1).inMilliseconds) {
        return null;
      }
      final ultima = await RepositorioVersiones(ref.read(httpClientProvider))
          .ultima();
      // Sin red la excepción salta antes: se reintenta al abrir otra vez.
      await prefs.setInt(claveUltimaConsultaVersion, ahora);
      return ultima != null && esVersionMayor(ultima.version, instalada)
          ? ultima
          : null;
    } on Exception {
      return null;
    }
  };
});
