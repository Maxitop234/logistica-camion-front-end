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

  /// Lanza una excepción ante un fallo de red, el tiempo agotado o una
  /// respuesta de GitHub sin una versión utilizable.
  Future<VersionPublicada> ultima() async {
    final respuesta = await _cliente
        .get(
          _ultimoRelease,
          headers: const <String, String>{
            'Accept': 'application/vnd.github+json',
          },
        )
        .timeout(const Duration(seconds: 8));
    if (respuesta.statusCode != 200) {
      throw http.ClientException('GitHub respondió ${respuesta.statusCode}');
    }
    final Object? cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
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
            final notas = cuerpo['body'];
            return VersionPublicada(
              version: etiqueta.replaceFirst('v', ''),
              enlaceApk: enlace,
              // Sin las marcas de negrita: el diálogo muestra texto plano.
              notas: notas is String ? notas.replaceAll('**', '').trim() : '',
            );
          }
        }
      }
    }
    throw const FormatException('Release sin un APK utilizable');
  }
}
