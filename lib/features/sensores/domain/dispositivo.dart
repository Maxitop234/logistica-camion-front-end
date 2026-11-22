/// Sensor IoT (ESP32 + ultrasónico) tal como lo entrega
/// `GET /api/v1/dispositivos`. El backend nunca envía el token: el sensor lo
/// retira solo cuando el administrador lo aprueba.
library;

/// Estado que ve el administrador (calculado por el backend).
enum EstadoConexion {
  enLinea('en_linea', 'En línea'),
  sinReportar('sin_reportar', 'Sin reportar'),
  esperandoLectura('esperando_lectura', 'Esperando lectura'),
  bateriaBaja('bateria_baja', 'Batería baja'),
  pendiente('pendiente', 'Pendiente'),
  desactivado('desactivado', 'Desactivado');

  const EstadoConexion(this.api, this.etiqueta);

  final String api;
  final String etiqueta;

  static EstadoConexion fromApi(String? v) => EstadoConexion.values.firstWhere(
    (EstadoConexion e) => e.api == v,
    orElse: () => EstadoConexion.pendiente,
  );
}

/// Punto al que está asignado un sensor.
class PuntoDeSensor {
  const PuntoDeSensor({
    required this.id,
    required this.nombre,
    this.direccion,
    this.porcentajeLlenado,
    this.estadoLlenado,
  });

  factory PuntoDeSensor.fromJson(Map<String, dynamic> json) => PuntoDeSensor(
    id: json['id'] as int,
    nombre: json['nombre'] as String? ?? '',
    direccion: json['direccion'] as String?,
    porcentajeLlenado: (json['porcentaje_llenado'] as num?)?.toInt(),
    estadoLlenado: json['estado_llenado'] as String?,
  );

  final int id;
  final String nombre;
  final String? direccion;
  final int? porcentajeLlenado;
  final String? estadoLlenado;
}

/// Una fila del historial corto de lecturas (válida o descartada).
class LecturaDeSensor {
  const LecturaDeSensor({
    required this.valida,
    required this.medidoEn,
    this.distanciaCm,
    this.porcentajeLlenado,
    this.motivo,
    this.bateriaVoltaje,
    this.rssiDbm,
  });

  factory LecturaDeSensor.fromJson(Map<String, dynamic> json) =>
      LecturaDeSensor(
        valida: json['valida'] as bool? ?? true,
        medidoEn: DateTime.tryParse(json['medido_en'] as String? ?? ''),
        distanciaCm: (json['distancia_cm'] as num?)?.toDouble(),
        porcentajeLlenado: (json['porcentaje_llenado'] as num?)?.toInt(),
        motivo: json['motivo'] as String?,
        bateriaVoltaje: (json['bateria_voltaje'] as num?)?.toDouble(),
        rssiDbm: (json['rssi_dbm'] as num?)?.toInt(),
      );

  final bool valida;
  final DateTime? medidoEn;
  final double? distanciaCm;
  final int? porcentajeLlenado;
  final String? motivo;
  final double? bateriaVoltaje;
  final int? rssiDbm;

  /// Texto del motivo por el que el servidor descartó la lectura.
  String get motivoEtiqueta => switch (motivo) {
    'sin_eco' => 'Sin eco',
    'zona_ciega' => 'Zona ciega',
    'fuera_de_rango' => 'Fuera de rango',
    _ => 'Inválida',
  };
}

class Dispositivo {
  const Dispositivo({
    required this.id,
    required this.codigoHardware,
    required this.estado,
    required this.estadoConexion,
    required this.tipoSensor,
    required this.conectividad,
    required this.alturaContenedorCm,
    required this.distanciaLlenoCm,
    required this.zonaCiegaCm,
    required this.intervaloLecturaSeg,
    this.punto,
    this.firmwareVersion,
    this.bateriaVoltaje,
    this.bateriaPorcentaje,
    this.rssiDbm,
    this.ultimaConexionEn,
    this.ultimaLecturaEn,
    this.ultimaDistanciaCm,
    this.minutosSinReportar,
    this.lecturasInvalidasSeguidas = 0,
    this.tokenPorRetirar = false,
    this.esSimulado = false,
    this.sinLecturas = false,
    this.notas,
    this.lecturas = const <LecturaDeSensor>[],
  });

  factory Dispositivo.fromJson(Map<String, dynamic> json) {
    final punto = json['punto'];
    final lecturas = json['lecturas'];
    return Dispositivo(
      id: json['id'] as int,
      codigoHardware: json['codigo_hardware'] as String? ?? '',
      estado: json['estado'] as String? ?? 'pendiente',
      estadoConexion: EstadoConexion.fromApi(
        json['estado_conexion'] as String?,
      ),
      punto: punto is Map<String, dynamic>
          ? PuntoDeSensor.fromJson(punto)
          : null,
      tipoSensor: json['tipo_sensor'] as String? ?? 'jsn_sr04t',
      conectividad: json['conectividad'] as String? ?? 'wifi',
      firmwareVersion: json['firmware_version'] as String?,
      alturaContenedorCm:
          (json['altura_contenedor_cm'] as num?)?.toDouble() ?? 0,
      distanciaLlenoCm: (json['distancia_lleno_cm'] as num?)?.toDouble() ?? 0,
      zonaCiegaCm: (json['zona_ciega_cm'] as num?)?.toDouble() ?? 0,
      intervaloLecturaSeg:
          (json['intervalo_lectura_seg'] as num?)?.toInt() ?? 0,
      bateriaVoltaje: (json['bateria_voltaje'] as num?)?.toDouble(),
      bateriaPorcentaje: (json['bateria_porcentaje'] as num?)?.toInt(),
      rssiDbm: (json['rssi_dbm'] as num?)?.toInt(),
      ultimaConexionEn: DateTime.tryParse(
        json['ultima_conexion_en'] as String? ?? '',
      ),
      ultimaLecturaEn: DateTime.tryParse(
        json['ultima_lectura_en'] as String? ?? '',
      ),
      ultimaDistanciaCm: (json['ultima_distancia_cm'] as num?)?.toDouble(),
      minutosSinReportar: (json['minutos_sin_reportar'] as num?)?.toInt(),
      lecturasInvalidasSeguidas:
          (json['lecturas_invalidas_seguidas'] as num?)?.toInt() ?? 0,
      tokenPorRetirar: json['token_por_retirar'] as bool? ?? false,
      esSimulado: json['es_simulado'] as bool? ?? false,
      sinLecturas: json['sin_lecturas'] as bool? ?? false,
      notas: json['notas'] as String?,
      lecturas: lecturas is List<dynamic>
          ? lecturas
                .whereType<Map<String, dynamic>>()
                .map(LecturaDeSensor.fromJson)
                .toList()
          : const <LecturaDeSensor>[],
    );
  }

  final int id;
  final String codigoHardware;
  final String estado;
  final EstadoConexion estadoConexion;
  final PuntoDeSensor? punto;
  final String tipoSensor;
  final String conectividad;
  final String? firmwareVersion;
  final double alturaContenedorCm;
  final double distanciaLlenoCm;
  final double zonaCiegaCm;
  final int intervaloLecturaSeg;
  final double? bateriaVoltaje;
  final int? bateriaPorcentaje;
  final int? rssiDbm;
  final DateTime? ultimaConexionEn;
  final DateTime? ultimaLecturaEn;
  final double? ultimaDistanciaCm;
  final int? minutosSinReportar;
  final int lecturasInvalidasSeguidas;
  final bool tokenPorRetirar;
  final bool esSimulado;

  /// Aún no envió ninguna lectura propia: el llenado del punto no es suyo.
  final bool sinLecturas;
  final String? notas;
  final List<LecturaDeSensor> lecturas;

  bool get esPendiente => estado == 'pendiente';
  bool get esActivo => estado == 'activo';
  bool get esDesactivado => estado == 'desactivado';

  /// Nombre del modelo de sensor para mostrar.
  String get tipoSensorEtiqueta => switch (tipoSensor) {
    'hc_sr04' => 'HC-SR04',
    'jsn_sr04t' => 'JSN-SR04T',
    _ => tipoSensor,
  };

  String get conectividadEtiqueta => switch (conectividad) {
    'wifi' => 'Wi-Fi',
    'lte_m' => 'LTE-M',
    'nb_iot' => 'NB-IoT',
    'lorawan' => 'LoRaWAN',
    _ => conectividad,
  };

  /// "hace 12 min", "hace 3 h" o "hace 2 d" según los minutos sin reportar.
  String get sinReportarTexto {
    final min = minutosSinReportar;
    if (min == null) {
      return 'Sin reportar aún';
    }
    if (min < 1) {
      return 'Recién reportó';
    }
    if (min < 60) {
      return 'Hace $min min';
    }
    if (min < 60 * 48) {
      return 'Hace ${min ~/ 60} h';
    }
    return 'Hace ${min ~/ (60 * 24)} d';
  }

  /// Intensidad de la señal en palabras (RSSI de Wi-Fi).
  String get senalEtiqueta {
    final rssi = rssiDbm;
    if (rssi == null) {
      return 'Sin dato';
    }
    if (rssi >= -60) {
      return 'Buena ($rssi dBm)';
    }
    if (rssi >= -75) {
      return 'Regular ($rssi dBm)';
    }
    return 'Débil ($rssi dBm)';
  }
}

/// Código que lleva la etiqueta del sensor. El QR trae `codigo_hardware|código`.
class CodigoEtiqueta {
  const CodigoEtiqueta({required this.codigoHardware, required this.codigo});

  final String codigoHardware;
  final String codigo;

  /// Separa lo que entrega un lector de QR (`ECO-0001|K7QM-2XPD-9F4T`).
  /// Devuelve null si el texto no tiene ambas partes.
  static CodigoEtiqueta? desdeQr(String texto) {
    final partes = texto.trim().split('|');
    if (partes.length != 2) {
      return null;
    }
    final hardware = partes[0].trim();
    final codigo = partes[1].trim();
    if (hardware.isEmpty || codigo.isEmpty) {
      return null;
    }
    return CodigoEtiqueta(codigoHardware: hardware, codigo: codigo);
  }
}
