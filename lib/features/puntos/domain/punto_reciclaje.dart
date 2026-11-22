import '../../licencia/domain/licencia_chofer.dart';
import '../../rutas/domain/estado_llenado.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Etiqueta de la API para los puntos que aún no tienen sector.
const String sinSectorEtiqueta = 'Sin sector';

/// Lista cerrada de sectores válidos de Temuco y Padre Las Casas.
const List<String> sectoresPuntoValidos = <String>[
  'Centro',
  'Poniente',
  'Oriente',
  'Norte',
  'Padre Las Casas',
];

/// Tipos válidos de un punto de reciclaje en el sistema.
enum TipoPunto {
  condominio('Condominio'),
  calle('Punto en calle');

  const TipoPunto(this.etiqueta);

  final String etiqueta;

  static TipoPunto fromApi(String? value) =>
      value == 'condominio' ? TipoPunto.condominio : TipoPunto.calle;
}

/// Etiqueta legible para el origen de la última actualización del nivel.
String etiquetaOrigenLectura(String origen) => switch (origen) {
  'sensor_iot' => 'Sensor IoT',
  'chofer' => 'Chofer',
  _ => 'Manual',
};

/// Medición histórica de nivel de llenado registrada en `lecturas_puntos`.
class LecturaPunto {
  const LecturaPunto({
    required this.id,
    required this.origen,
    required this.porcentajeLlenado,
    required this.estadoLlenado,
    this.distanciaCm,
    this.bateriaVoltaje,
    this.medidoEn,
  });

  factory LecturaPunto.fromJson(Map<String, dynamic> json) => LecturaPunto(
    id: json['id'] as int,
    origen: (json['origen'] as String?) ?? 'manual',
    distanciaCm: (json['distancia_cm'] as num?)?.toDouble(),
    porcentajeLlenado: (json['porcentaje_llenado'] as num?)?.toInt() ?? 0,
    estadoLlenado: EstadoLlenado.fromApi(json['estado_llenado'] as String?),
    bateriaVoltaje: (json['bateria_voltaje'] as num?)?.toDouble(),
    medidoEn: _parseFecha(json['medido_en']),
  );

  final int id;
  final String origen;
  final double? distanciaCm;
  final int porcentajeLlenado;
  final EstadoLlenado estadoLlenado;
  final double? bateriaVoltaje;
  final DateTime? medidoEn;
}

/// Punto de reciclaje persistido en el backend (con soporte para sensores ESP32).
class PuntoReciclaje {
  const PuntoReciclaje({
    required this.id,
    required this.nombre,
    this.nombreAutomatico = false,
    required this.direccion,
    required this.tipoPunto,
    this.sectorId,
    this.sector,
    this.sectorResuelto = sinSectorEtiqueta,
    this.requiereRevision = false,
    required this.posicion,
    required this.porcentajeLlenado,
    required this.estadoLlenado,
    this.sinMedicion = false,
    this.estadoVigente = false,
    required this.origenActualizacion,
    this.ultimaActualizacion,
    this.alturaContenedorCm = 120.0,
    this.tieneSensor = false,
    this.sensorCodigo,
    this.bateriaVoltaje,
    this.ultimoHeartbeatIot,
    this.activo = true,
    this.lecturas = const <LecturaPunto>[],
  });

  factory PuntoReciclaje.fromJson(Map<String, dynamic> json) {
    final porcentajeRaw = (json['porcentaje_llenado'] as num?)?.toInt();
    final porcentaje = porcentajeRaw ?? 0;
    final estadoRaw = json['estado_llenado'] as String?;
    final lecturasRaw = json['lecturas'] as List<dynamic>? ?? const <dynamic>[];

    return PuntoReciclaje(
      id: json['id'] as int,
      nombre: (json['nombre'] as String?) ?? '',
      nombreAutomatico: (json['nombre_automatico'] as bool?) ?? false,
      direccion: (json['direccion'] as String?) ?? '',
      tipoPunto: TipoPunto.fromApi(json['tipo_punto'] as String?),
      sectorId: (json['sector_id'] as num?)?.toInt(),
      sector: json['sector'] as String?,
      sectorResuelto:
          (json['sector_resuelto'] as String?) ??
          (json['sector'] as String?) ??
          sinSectorEtiqueta,
      requiereRevision: (json['requiere_revision'] as bool?) ?? false,
      posicion: GeoPunto(
        (json['latitud'] as num).toDouble(),
        (json['longitud'] as num).toDouble(),
      ),
      porcentajeLlenado: porcentaje,
      estadoLlenado: estadoRaw == null
          ? EstadoLlenado.fromPorcentaje(porcentaje)
          : EstadoLlenado.fromApi(estadoRaw),
      // ADR-0013: sin estado (ni porcentaje) el punto nunca fue medido.
      sinMedicion: estadoRaw == null && porcentajeRaw == null,
      estadoVigente:
          (json['estado_vigente'] as bool?) ??
          (estadoRaw != null || porcentajeRaw != null),
      origenActualizacion:
          (json['origen_actualizacion'] as String?) ?? 'manual',
      ultimaActualizacion: _parseFecha(json['ultima_actualizacion_estado']),
      alturaContenedorCm:
          (json['altura_contenedor_cm'] as num?)?.toDouble() ?? 120.0,
      tieneSensor: (json['tiene_sensor'] as bool?) ?? false,
      sensorCodigo: json['sensor_codigo'] as String?,
      bateriaVoltaje: (json['bateria_voltaje'] as num?)?.toDouble(),
      ultimoHeartbeatIot: _parseFecha(json['ultimo_heartbeat_iot']),
      activo: (json['activo'] as bool?) ?? true,
      lecturas: lecturasRaw
          .whereType<Map<String, dynamic>>()
          .map(LecturaPunto.fromJson)
          .toList(),
    );
  }

  final int id;
  final String nombre;
  final bool nombreAutomatico;
  final String direccion;
  final TipoPunto tipoPunto;

  /// Sector real del punto (`sector_id`); `null` si aún no tiene uno.
  final int? sectorId;

  /// Nombre del sector, o `null` si no tiene.
  final String? sector;
  final String sectorResuelto;

  /// Ubicación o sector por confirmar (bandeja "Por revisar" de FE-05).
  final bool requiereRevision;
  final GeoPunto posicion;

  /// Porcentaje de llenado; `0` cuando [sinMedicion] (no significa vacío).
  final int porcentajeLlenado;
  final EstadoLlenado estadoLlenado;

  /// El punto nunca fue medido (`estado_llenado` y `porcentaje_llenado` en
  /// `null`): se muestra como "sin medición", nunca como vacío (ADR-0013).
  final bool sinMedicion;

  /// El estado aún es vigente; si no, el punto cuenta como desconocido.
  final bool estadoVigente;
  final String origenActualizacion;
  final DateTime? ultimaActualizacion;
  final double alturaContenedorCm;
  final bool tieneSensor;
  final String? sensorCodigo;
  final double? bateriaVoltaje;
  final DateTime? ultimoHeartbeatIot;
  final bool activo;
  final List<LecturaPunto> lecturas;

  bool get listoParaRecolectar =>
      activo && !sinMedicion && estadoLlenado.listoParaRecolectar;
}

/// Respuesta de generación o rotación de token para un sensor físico ESP32.
class TokenSensorGenerado {
  const TokenSensorGenerado({
    required this.token,
    required this.sensorCodigo,
    required this.endpointIot,
    required this.ejemploPayload,
    required this.punto,
  });

  factory TokenSensorGenerado.fromJson(Map<String, dynamic> json) =>
      TokenSensorGenerado(
        token: json['token'] as String,
        sensorCodigo: (json['sensor_codigo'] as String?) ?? '',
        endpointIot:
            (json['endpoint_iot'] as String?) ?? '/api/v1/iot/lecturas',
        ejemploPayload:
            (json['ejemplo_payload'] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
        punto: PuntoReciclaje.fromJson(json['punto'] as Map<String, dynamic>),
      );

  final String token;
  final String sensorCodigo;
  final String endpointIot;
  final Map<String, dynamic> ejemploPayload;
  final PuntoReciclaje punto;
}

/// Propuesta de nuevo punto de reciclaje enviada por un chofer.
class SolicitudPunto {
  const SolicitudPunto({
    required this.id,
    required this.nombre,
    this.nombreAutomatico = true,
    required this.direccion,
    required this.tipoPunto,
    this.sector,
    this.sectorResuelto = sinSectorEtiqueta,
    required this.posicion,
    required this.estado,
    this.observacion,
    this.puntoCreadoId,
    this.motivoRechazo,
    this.createdAt,
    this.resueltaEn,
    this.resueltaPor,
    this.choferNombre,
    this.choferEmail,
  });

  factory SolicitudPunto.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer'] as Map<String, dynamic>?;
    final resueltaPor = json['resuelta_por'] as Map<String, dynamic>?;
    return SolicitudPunto(
      id: json['id'] as int,
      nombre: (json['nombre'] as String?) ?? '',
      nombreAutomatico: (json['nombre_automatico'] as bool?) ?? true,
      direccion: (json['direccion'] as String?) ?? '',
      tipoPunto: TipoPunto.fromApi(json['tipo_punto'] as String?),
      sector: json['sector'] as String?,
      sectorResuelto:
          (json['sector_resuelto'] as String?) ??
          (json['sector'] as String?) ??
          sinSectorEtiqueta,
      posicion: GeoPunto(
        (json['latitud'] as num).toDouble(),
        (json['longitud'] as num).toDouble(),
      ),
      estado: (json['estado'] as String?) ?? 'pendiente',
      observacion: json['observacion'] as String?,
      puntoCreadoId: json['punto_creado_id'] as int?,
      motivoRechazo: json['motivo_rechazo'] as String?,
      createdAt: _parseFecha(json['created_at']),
      resueltaEn: _parseFecha(json['resuelta_en']),
      resueltaPor: resueltaPor == null
          ? null
          : UsuarioResumen.fromJson(resueltaPor),
      choferNombre: chofer?['nombre'] as String?,
      choferEmail: chofer?['email'] as String?,
    );
  }

  final int id;
  final String nombre;
  final bool nombreAutomatico;
  final String direccion;
  final TipoPunto tipoPunto;
  final String? sector;
  final String sectorResuelto;
  final GeoPunto posicion;
  final String estado;
  final String? observacion;
  final int? puntoCreadoId;
  final String? motivoRechazo;
  final DateTime? createdAt;
  final DateTime? resueltaEn;
  final UsuarioResumen? resueltaPor;
  final String? choferNombre;
  final String? choferEmail;

  bool get esPendiente => estado == 'pendiente';
  bool get esAprobada => estado == 'aprobada';
  bool get esRechazada => estado == 'rechazada';

  String get etiquetaEstado => switch (estado) {
    'aprobada' => 'Aprobada',
    'rechazada' => 'Rechazada',
    _ => 'Pendiente',
  };
}

class NotificacionesPuntos {
  const NotificacionesPuntos({
    required this.solicitudes,
    required this.pendientesCount,
  });

  const NotificacionesPuntos.vacias()
    : solicitudes = const <SolicitudPunto>[],
      pendientesCount = 0;

  final List<SolicitudPunto> solicitudes;
  final int pendientesCount;
}

/// Resultado de geocodificación inversa desde `GET /api/v1/geocodificacion/inversa`.
class ResultadoGeocodificacion {
  const ResultadoGeocodificacion({
    required this.encontrado,
    this.nombre,
    this.direccion,
    this.desdeCache = false,
  });

  const ResultadoGeocodificacion.vacio()
    : encontrado = false,
      nombre = null,
      direccion = null,
      desdeCache = false;

  factory ResultadoGeocodificacion.fromJson(Map<String, dynamic> json) =>
      ResultadoGeocodificacion(
        encontrado: (json['encontrado'] as bool?) ?? false,
        nombre: (json['nombre'] as String?)?.trim(),
        direccion: (json['direccion'] as String?)?.trim(),
        desdeCache: (json['desde_cache'] as bool?) ?? false,
      );

  final bool encontrado;
  final String? nombre;
  final String? direccion;
  final bool desdeCache;

  bool get tieneDatos =>
      encontrado &&
      ((nombre != null && nombre!.isNotEmpty) ||
          (direccion != null && direccion!.isNotEmpty));
}

DateTime? _parseFecha(Object? value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;
