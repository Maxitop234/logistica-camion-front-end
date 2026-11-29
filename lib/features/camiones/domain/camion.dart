import 'arriendo.dart';

/// Estados operativos válidos de un camión y su etiqueta.
const Map<String, String> estadosOperativos = <String, String>{
  'disponible': 'Disponible',
  'en_ruta': 'En ruta',
  'mantenimiento': 'Mantenimiento',
  'inactivo': 'Inactivo',
};

/// Ruta pendiente, `planificada` o `en_curso` que ocupa a un chofer o a un camión
/// (`ruta_activa` en `/choferes` y `/camiones`).
class RutaQueOcupa {
  const RutaQueOcupa({
    required this.id,
    required this.enCurso,
    this.pendiente = false,
  });

  /// `null` si [json] no trae una ruta.
  static RutaQueOcupa? fromJson(Object? json) {
    if (json is! Map<String, dynamic> || json['id'] is! int) {
      return null;
    }
    return RutaQueOcupa(
      id: json['id'] as int,
      enCurso: json['estado'] == 'en_curso',
      pendiente: json['estado'] == 'pendiente_ubicacion',
    );
  }

  final int id;
  final bool enCurso;

  /// Espera el GPS del chofer.
  final bool pendiente;

  /// Por ejemplo "la ruta #12 en curso".
  String get descripcion =>
      'la ruta #$id ${enCurso
          ? 'en curso'
          : pendiente
          ? 'pendiente de ubicación'
          : 'planificada'}';
}

/// Camión tal como lo devuelve `/api/v1/camiones`.
class Camion {
  const Camion({
    required this.id,
    required this.patente,
    required this.marca,
    required this.modelo,
    required this.anio,
    required this.capacidadKg,
    this.rendimientoKmL,
    this.arriendoMonto,
    this.arriendoPeriodo = PeriodoArriendo.dia,
    this.arrendado = true,
    required this.estadoOperativo,
    this.choferId,
    this.choferNombre,
    this.motivoDesactivacion,
    this.desactivadoEn,
    this.rutaActiva,
  });

  factory Camion.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer_actual'] as Map<String, dynamic>?;
    final desactivadoRaw = json['desactivado_en'];
    return Camion(
      id: json['id'] as int,
      patente: json['patente'] as String,
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      anio: json['anio'] as int,
      capacidadKg: double.parse(json['capacidad_kg'].toString()),
      rendimientoKmL: json['rendimiento_km_l'] == null
          ? null
          : double.tryParse(json['rendimiento_km_l'].toString()),
      arriendoMonto: (json['arriendo_monto'] as num?)?.toInt(),
      arriendoPeriodo: PeriodoArriendo.desdeApi(json['arriendo_periodo']),
      arrendado: json['arrendado'] as bool? ?? true,
      estadoOperativo: json['estado_operativo'] as String,
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
      motivoDesactivacion: json['motivo_desactivacion'] as String?,
      desactivadoEn: desactivadoRaw is String && desactivadoRaw.isNotEmpty
          ? DateTime.tryParse(desactivadoRaw)
          : null,
      rutaActiva: RutaQueOcupa.fromJson(json['ruta_activa']),
    );
  }

  final int id;
  final String patente;
  final String marca;
  final String modelo;
  final int anio;
  final double capacidadKg;
  final double? rendimientoKmL;
  final int? arriendoMonto;
  final PeriodoArriendo arriendoPeriodo;

  /// Un camión propio no tiene costo de arriendo.
  final bool arrendado;
  final String estadoOperativo;
  final int? choferId;
  final String? choferNombre;
  final String? motivoDesactivacion;
  final DateTime? desactivadoEn;

  /// Ruta planificada o en curso que lo ocupa (null si está libre).
  final RutaQueOcupa? rutaActiva;
}
