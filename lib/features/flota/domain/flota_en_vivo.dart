import '../../choferes/domain/avatar_config.dart';
import '../../rutas/domain/polyline.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Estado de frescura de la señal GPS del camión (SLA ≤ 30 s).
enum EstadoSenalGps {
  enLinea('En línea'),
  atrasada('Señal atrasada'),
  sinSenal('Sin señal');

  const EstadoSenalGps(this.etiqueta);

  final String etiqueta;

  static EstadoSenalGps fromApi(String? value) => switch (value) {
    'en_linea' => EstadoSenalGps.enLinea,
    'atrasada' => EstadoSenalGps.atrasada,
    _ => EstadoSenalGps.sinSenal,
  };
}

/// Posición y estado operativo real de un camión (`GET /api/v1/gps/flota`).
class CamionEnMapa {
  const CamionEnMapa({
    required this.id,
    required this.patente,
    required this.chofer,
    this.marca = '',
    this.modelo = '',
    this.estadoOperativo = 'disponible',
    this.choferId,
    this.choferAvatar = AvatarConfig.predeterminado,
    this.posicion,
    required this.velocidadKmh,
    required this.enRuta,
    required this.paradasAtendidas,
    required this.paradasTotales,
    this.ultimaActualizacion,
    this.antiguedadSegundos,
    this.estadoSenal = EstadoSenalGps.sinSenal,
    this.rutaActivaId,
    this.distanciaEstimadaKm,
    this.distanciaRealKm = 0,
  });

  factory CamionEnMapa.fromJson(Map<String, dynamic> json) {
    final choferJson = json['chofer'] as Map<String, dynamic>?;
    final posJson = json['posicion'] as Map<String, dynamic>?;
    final rutaJson = json['ruta_activa'] as Map<String, dynamic>?;
    final ultimaRaw = json['ultima_actualizacion_gps'] as String?;

    return CamionEnMapa(
      id: json['id'] as int,
      patente: (json['patente'] as String?) ?? '',
      marca: (json['marca'] as String?) ?? '',
      modelo: (json['modelo'] as String?) ?? '',
      estadoOperativo: (json['estado_operativo'] as String?) ?? 'disponible',
      enRuta: (json['en_ruta'] as bool?) ?? false,
      choferId: choferJson?['id'] as int?,
      chofer: (choferJson?['nombre'] as String?) ?? 'Sin chofer',
      choferAvatar: AvatarConfig.fromJson(
        choferJson?['avatar'] as Map<String, dynamic>?,
      ),
      posicion: posJson == null
          ? null
          : GeoPunto(
              (posJson['latitud'] as num).toDouble(),
              (posJson['longitud'] as num).toDouble(),
            ),
      velocidadKmh: (json['velocidad_kmh'] as num?)?.toDouble() ?? 0,
      ultimaActualizacion: ultimaRaw == null
          ? null
          : DateTime.tryParse(ultimaRaw)?.toLocal(),
      antiguedadSegundos: (json['antiguedad_segundos'] as num?)?.toInt(),
      estadoSenal: EstadoSenalGps.fromApi(json['estado_senal'] as String?),
      rutaActivaId: rutaJson?['id'] as int?,
      paradasAtendidas: (rutaJson?['paradas_atendidas'] as num?)?.toInt() ?? 0,
      paradasTotales: (rutaJson?['paradas_totales'] as num?)?.toInt() ?? 0,
      distanciaEstimadaKm: (rutaJson?['distancia_estimada_km'] as num?)
          ?.toDouble(),
      distanciaRealKm:
          (rutaJson?['distancia_real_km'] as num?)?.toDouble() ?? 0,
    );
  }

  final int id;
  final String patente;
  final String marca;
  final String modelo;
  final String estadoOperativo;
  final int? choferId;
  final String chofer;
  final AvatarConfig choferAvatar;
  final GeoPunto? posicion;
  final double velocidadKmh;
  final bool enRuta;
  final int paradasAtendidas;
  final int paradasTotales;
  final DateTime? ultimaActualizacion;
  final int? antiguedadSegundos;
  final EstadoSenalGps estadoSenal;
  final int? rutaActivaId;
  final double? distanciaEstimadaKm;
  final double distanciaRealKm;

  String get descripcionAntiguedad {
    final seg = antiguedadSegundos;
    if (seg == null) {
      return 'Sin señal GPS';
    }
    if (seg < 60) {
      return 'Hace $seg s';
    }
    final min = seg ~/ 60;
    if (min < 60) {
      return 'Hace $min min';
    }
    final horas = min ~/ 60;
    return 'Hace $horas h';
  }
}

/// Fotografía de la flota real obtenida desde `GET /api/v1/gps/flota`.
class FlotaEnVivo {
  const FlotaEnVivo({
    required this.camiones,
    required this.actualizadoEn,
    required this.consultas,
  });

  final List<CamionEnMapa> camiones;
  final DateTime actualizadoEn;

  /// Número de consultas realizadas desde que se abrió la vista.
  final int consultas;

  int get camionesEnRuta => camiones.where((CamionEnMapa c) => c.enRuta).length;
}

/// Traza GPS real de una ruta comparada contra su polilínea planificada
/// (`GET /api/v1/rutas/{ruta}/traza`).
class TrazaRuta {
  const TrazaRuta({
    required this.rutaId,
    required this.patente,
    required this.choferNombre,
    required this.distanciaEstimadaKm,
    required this.distanciaRealKm,
    required this.puntosPlanificados,
    required this.puntosReales,
  });

  factory TrazaRuta.fromJson(Map<String, dynamic> json) {
    final camion = json['camion'] as Map<String, dynamic>?;
    final chofer = json['chofer'] as Map<String, dynamic>?;
    final encoded = json['encoded_polyline'] as String?;
    var planificados = const <GeoPunto>[];
    if (encoded != null && encoded.isNotEmpty) {
      try {
        planificados = decodePolyline(encoded);
      } on FormatException {
        planificados = const <GeoPunto>[];
      }
    }
    final puntosRaw = json['puntos'] as List<dynamic>? ?? const <dynamic>[];
    final reales = <GeoPunto>[
      for (final Object? item in puntosRaw)
        if (item is Map<String, dynamic> &&
            item['latitud'] is num &&
            item['longitud'] is num)
          GeoPunto(
            (item['latitud'] as num).toDouble(),
            (item['longitud'] as num).toDouble(),
          ),
    ];

    return TrazaRuta(
      rutaId: json['ruta_id'] as int,
      patente: (camion?['patente'] as String?) ?? '',
      choferNombre: (chofer?['nombre'] as String?) ?? 'Sin chofer',
      distanciaEstimadaKm:
          (json['distancia_estimada_km'] as num?)?.toDouble() ?? 0,
      distanciaRealKm: (json['distancia_real_km'] as num?)?.toDouble() ?? 0,
      puntosPlanificados: planificados,
      puntosReales: reales,
    );
  }

  final int rutaId;
  final String patente;
  final String choferNombre;
  final double distanciaEstimadaKm;
  final double distanciaRealKm;
  final List<GeoPunto> puntosPlanificados;
  final List<GeoPunto> puntosReales;
}
