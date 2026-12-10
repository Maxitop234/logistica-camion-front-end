/// Aviso de privacidad vigente (`GET /auth/aviso-privacidad`, Ley 21.719).
class AvisoPrivacidad {
  const AvisoPrivacidad({
    required this.version,
    required this.titulo,
    required this.responsable,
    required this.secciones,
    this.contacto,
  });

  factory AvisoPrivacidad.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] ?? json) as Map<String, dynamic>;
    final secciones = data['secciones'];
    return AvisoPrivacidad(
      version: data['version'] as String? ?? '',
      titulo: data['titulo'] as String? ?? 'Aviso de privacidad',
      responsable: data['responsable'] as String? ?? '',
      contacto: data['contacto'] as String?,
      secciones: secciones is List
          ? secciones
                .whereType<Map<String, dynamic>>()
                .map(
                  (Map<String, dynamic> s) => (
                    titulo: s['titulo'] as String? ?? '',
                    texto: s['texto'] as String? ?? '',
                  ),
                )
                .toList()
          : const <({String titulo, String texto})>[],
    );
  }

  final String version;
  final String titulo;
  final String responsable;
  final String? contacto;
  final List<({String titulo, String texto})> secciones;
}
