import '../../rutas/domain/estado_llenado.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Posición actual de un camión en el mapa (lo que entregará
/// `GET /api/v1/gps/flota`).
class CamionEnMapa {
  const CamionEnMapa({
    required this.id,
    required this.patente,
    required this.chofer,
    required this.posicion,
    required this.velocidadKmh,
    required this.enRuta,
    required this.paradasAtendidas,
    required this.paradasTotales,
    required this.ultimaActualizacion,
  });

  final int id;
  final String patente;
  final String chofer;
  final GeoPunto posicion;
  final double velocidadKmh;
  final bool enRuta;
  final int paradasAtendidas;
  final int paradasTotales;
  final DateTime ultimaActualizacion;
}

/// Contenedor con su sensor IoT (ESP32 + HC-SR04 / HX711).
class ContenedorIot {
  const ContenedorIot({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.posicion,
    required this.porcentaje,
    required this.tipoSensor,
    required this.bateriaVoltaje,
    required this.ultimoHeartbeat,
    this.falla = false,
  });

  final int id;
  final String nombre;
  final String direccion;
  final GeoPunto posicion;
  final int porcentaje;
  final String tipoSensor;
  final double bateriaVoltaje;
  final DateTime ultimoHeartbeat;

  /// Sensor sin reportar (estado `falla` del dispositivo).
  final bool falla;

  EstadoLlenado get estado => EstadoLlenado.fromPorcentaje(porcentaje);
}

/// Foto de la flota y los contenedores en un instante.
class FlotaEnVivo {
  const FlotaEnVivo({
    required this.camiones,
    required this.contenedores,
    required this.actualizadoEn,
    required this.consultas,
  });

  final List<CamionEnMapa> camiones;
  final List<ContenedorIot> contenedores;
  final DateTime actualizadoEn;

  /// Número de consultas de polling hechas desde que se abrió la vista.
  final int consultas;

  int get camionesEnRuta => camiones.where((CamionEnMapa c) => c.enRuta).length;

  int get contenedoresListos => contenedores
      .where((ContenedorIot c) => c.estado.listoParaRecolectar)
      .length;
}
