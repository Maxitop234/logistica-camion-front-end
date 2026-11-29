/// Versión de la app publicada para instalar.
class VersionPublicada {
  const VersionPublicada({
    required this.version,
    required this.enlaceApk,
    this.notas = '',
  });

  /// Número `X.Y.Z`.
  final String version;

  /// Enlace directo de descarga del APK.
  final Uri enlaceApk;

  /// Notas de la versión en texto plano; vacío si no trae.
  final String notas;
}

/// Convierte `X.Y.Z` o `vX.Y.Z` en sus tres números; `null` si no cumple.
List<int>? partesDeVersion(String texto) {
  final m = RegExp(r'^v?(\d{1,9})\.(\d{1,9})\.(\d{1,9})$').firstMatch(texto);
  if (m == null) {
    return null;
  }
  return <int>[for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)];
}

/// Si [publicada] es posterior a [instalada]. Ante un texto ilegible, `false`.
bool esVersionMayor(String publicada, String instalada) {
  final a = partesDeVersion(publicada);
  final b = partesDeVersion(instalada);
  if (a == null || b == null) {
    return false;
  }
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) {
      return a[i] > b[i];
    }
  }
  return false;
}
