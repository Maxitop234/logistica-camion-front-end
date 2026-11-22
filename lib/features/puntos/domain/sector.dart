/// Sector de recolección real de Somos Terranova (`GET /api/v1/sectores`).
///
/// Agrupa puntos de reciclaje que se visitan en días fijos de la semana
/// (`diasRecoleccion`, días ISO: 1 = lunes).
class Sector {
  const Sector({
    required this.id,
    required this.nombre,
    this.diasRecoleccion = const <int>[],
    this.diasRecoleccionNombres = const <String>[],
    this.periodicidadSemanal = 0,
    this.puntosEsperados,
    this.puntosCount,
    this.descripcion,
    this.activo = true,
  });

  factory Sector.fromJson(Map<String, dynamic> json) => Sector(
    id: json['id'] as int,
    nombre: (json['nombre'] as String?) ?? '',
    diasRecoleccion: (json['dias_recoleccion'] as List<dynamic>? ?? const [])
        .whereType<num>()
        .map((num d) => d.toInt())
        .toList(),
    diasRecoleccionNombres:
        (json['dias_recoleccion_nombres'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList(),
    periodicidadSemanal: (json['periodicidad_semanal'] as num?)?.toInt() ?? 0,
    puntosEsperados: (json['puntos_esperados'] as num?)?.toInt(),
    puntosCount: (json['puntos_count'] as num?)?.toInt(),
    descripcion: json['descripcion'] as String?,
    activo: (json['activo'] as bool?) ?? true,
  );

  final int id;
  final String nombre;
  final List<int> diasRecoleccion;
  final List<String> diasRecoleccionNombres;
  final int periodicidadSemanal;
  final int? puntosEsperados;
  final int? puntosCount;
  final String? descripcion;
  final bool activo;

  /// Ej. "Las Quilas, centro · martes y viernes".
  String get etiqueta {
    if (diasRecoleccionNombres.isEmpty) {
      return nombre;
    }
    final dias = diasRecoleccionNombres.length == 1
        ? diasRecoleccionNombres.first
        : '${diasRecoleccionNombres.sublist(0, diasRecoleccionNombres.length - 1).join(', ')} y ${diasRecoleccionNombres.last}';
    return '$nombre · $dias';
  }
}
