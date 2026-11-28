import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/version_publicada.dart';

/// Consulta sin autenticación el último release del repositorio público de
/// versiones. No usa el cliente de la API: así nunca viaja el token de sesión.
class RepositorioVersiones {
  const RepositorioVersiones(this._cliente);

  static const String repositorio = 'nelsonpt-sys/ecoruta-releases';

  static final Uri _ultimoRelease = Uri.https(
    'api.github.com',
    '/repos/$repositorio/releases/latest',
  );

  final http.Client _cliente;

  /// `null` si GitHub respondió sin una versión utilizable. Un fallo de red o
  /// el tiempo agotado se propagan como excepción.
  Future<VersionPublicada?> ultima() async {
    final respuesta = await _cliente
        .get(
          _ultimoRelease,
          headers: const <String, String>{
            'Accept': 'application/vnd.github+json',
          },
        )
        .timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) {
      return null;
    }
    final Object? cuerpo;
    try {
      cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
    } on FormatException {
      return null;
    }
    if (cuerpo
        case {
          'tag_name': final String etiqueta,
          'assets': final List<Object?> archivos,
        }
        when partesDeVersion(etiqueta) != null) {
      for (final archivo in archivos) {
        if (archivo case {'browser_download_url': final String url}) {
          final enlace = Uri.tryParse(url);
          if (enlace != null &&
              enlace.scheme == 'https' &&
              enlace.host == 'github.com' &&
              enlace.path.startsWith('/$repositorio/releases/download/') &&
              enlace.path.endsWith('.apk')) {
            return VersionPublicada(
              version: etiqueta.replaceFirst('v', ''),
              enlaceApk: enlace,
            );
          }
        }
      }
    }
    return null;
  }
}
