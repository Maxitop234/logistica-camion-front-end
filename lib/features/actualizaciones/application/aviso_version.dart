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

/// Número de compilación del APK (el que va tras `+`); vacío si no se conoce.
final numeroCompilacionProvider = Provider<String>(
  (Ref ref) => AppConfig.appBuild,
);

const String claveUltimaConsultaVersion = 'actualizacion_ultima_consulta';

typedef BuscarVersionNueva = Future<VersionPublicada?> Function();

/// Consulta al instante si hay una versión posterior a la instalada; `null` si
/// no la hay. Lanza una excepción si no se pudo comprobar.
final comprobarVersionProvider = Provider<BuscarVersionNueva>((Ref ref) {
  return () async {
    final instalada = ref.read(versionInstaladaProvider);
    if (instalada == null) {
      return null;
    }
    final prefs = ref.read(sharedPreferencesProvider);
    final ultima = await RepositorioVersiones(ref.read(httpClientProvider))
        .ultima();
    // Solo se anota tras una respuesta válida: un fallo no gasta el día.
    await prefs.setInt(
      claveUltimaConsultaVersion,
      DateTime.now().millisecondsSinceEpoch,
    );
    return esVersionMayor(ultima.version, instalada) ? ultima : null;
  };
});

/// Revisión automática: como máximo una vez cada 24 h. Nunca lanza: sin
/// internet o si GitHub falla devuelve `null`.
final buscarVersionNuevaProvider = Provider<BuscarVersionNueva>((Ref ref) {
  return () async {
    try {
      final antes = ref
          .read(sharedPreferencesProvider)
          .getInt(claveUltimaConsultaVersion);
      final ahora = DateTime.now().millisecondsSinceEpoch;
      if (antes != null &&
          (ahora - antes).abs() < const Duration(days: 1).inMilliseconds) {
        return null;
      }
      return await ref.read(comprobarVersionProvider)();
    } on Exception {
      return null;
    }
  };
});
