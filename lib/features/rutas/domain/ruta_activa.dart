import 'estado_llenado.dart';
import 'reparto_rutas.dart' show Criterio;
import 'trayecto.dart';

/// Estados de una ruta (`rutas.estado`).
enum EstadoRuta {
  pendienteUbicacion('Pendiente de ubicación'),
  planificada('Planificada'),
  enCurso('En curso'),
  completada('Completada'),
  cancelada('Cancelada');

  const EstadoRuta(this.etiqueta);

  final String etiqueta;

  String get api => switch (this) {
    EstadoRuta.enCurso => 'en_curso',
    EstadoRuta.pendienteUbicacion => 'pendiente_ubicacion',
    _ => name,
  };

  static EstadoRuta fromApi(String? value) {
    for (final EstadoRuta e in EstadoRuta.values) {
      if (e.api == value) {
        return e;
      }
    }
    return EstadoRuta.planificada;
  }
}

/// Estados de una parada de la ruta (`ruta_puntos.estado_parada`).
enum EstadoParada {
  pendiente('Pendiente'),
  recolectado('Recolectado'),
  omitido('Omitido');

  const EstadoParada(this.etiqueta);

  final String etiqueta;

  static EstadoParada fromApi(String? value) {
    for (final EstadoParada e in EstadoParada.values) {
      if (e.name == value) {
        return e;
      }
    }
    return EstadoParada.pendiente;
  }
}

/// Coordenada geográfica (grados decimales).
class GeoPunto {
  const GeoPunto(this.latitud, this.longitud);

  final double latitud;
  final double longitud;
}

double _decimal(Object? v) => double.parse(v.toString());

DateTime? _fecha(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Parada ordenada de la ruta (`ruta_puntos` + datos del `punto`).
class Parada {
  const Parada({
    required this.id,
    required this.puntoId,
    required this.orden,
    required this.nombre,
    required this.direccion,
    required this.ubicacion,
    required this.estadoLlenadoInicial,
    required this.estado,
    this.distanciaTramoKm,
    this.duracionTramoMin,
    this.horaEstimada,
    this.horaReal,
    this.observaciones,
    this.pendienteSincronizar = false,
  });

  factory Parada.fromJson(Map<String, dynamic> json) {
    final punto = json['punto'] as Map<String, dynamic>;
    return Parada(
      id: json['id'] as int,
      puntoId: punto['id'] as int,
      orden: json['orden_parada'] as int,
      nombre: punto['nombre'] as String,
      direccion: (punto['direccion'] as String?) ?? '',
      ubicacion: GeoPunto(
        _decimal(punto['latitud']),
        _decimal(punto['longitud']),
      ),
      estadoLlenadoInicial: EstadoLlenado.fromApi(
        json['estado_llenado_inicial'] as String?,
      ),
      estado: EstadoParada.fromApi(json['estado_parada'] as String?),
      distanciaTramoKm: json['distancia_tramo_km'] == null
          ? null
          : _decimal(json['distancia_tramo_km']),
      duracionTramoMin: json['duracion_tramo_min'] as int?,
      horaEstimada: _fecha(json['hora_estimada_llegada']),
      horaReal: _fecha(json['hora_real_recoleccion']),
      observaciones: json['observaciones'] as String?,
    );
  }

  /// Id de `ruta_puntos`.
  final int id;
  final int puntoId;
  final int orden;
  final String nombre;
  final String direccion;
  final GeoPunto ubicacion;
  final EstadoLlenado estadoLlenadoInicial;
  final EstadoParada estado;
  final double? distanciaTramoKm;
  final int? duracionTramoMin;
  final DateTime? horaEstimada;
  final DateTime? horaReal;
  final String? observaciones;

  /// `true` si se marcó en el teléfono y aún está en la cola offline.
  final bool pendienteSincronizar;

  bool get recolectada => estado == EstadoParada.recolectado;

  Parada marcarRecolectada({
    required DateTime hora,
    String? observaciones,
    required bool pendienteSincronizar,
  }) {
    return Parada(
      id: id,
      puntoId: puntoId,
      orden: orden,
      nombre: nombre,
      direccion: direccion,
      ubicacion: ubicacion,
      estadoLlenadoInicial: estadoLlenadoInicial,
      estado: EstadoParada.recolectado,
      distanciaTramoKm: distanciaTramoKm,
      duracionTramoMin: duracionTramoMin,
      horaEstimada: horaEstimada,
      horaReal: hora,
      observaciones: observaciones ?? this.observaciones,
      pendienteSincronizar: pendienteSincronizar,
    );
  }

  /// La parada vuelve a pendiente (su recolección fue rechazada o descartada).
  Parada desmarcarRecolectada() {
    return Parada(
      id: id,
      puntoId: puntoId,
      orden: orden,
      nombre: nombre,
      direccion: direccion,
      ubicacion: ubicacion,
      estadoLlenadoInicial: estadoLlenadoInicial,
      estado: EstadoParada.pendiente,
      distanciaTramoKm: distanciaTramoKm,
      duracionTramoMin: duracionTramoMin,
      horaEstimada: horaEstimada,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'orden_parada': orden,
    'estado_llenado_inicial': estadoLlenadoInicial.name,
    'estado_parada': estado.name,
    'distancia_tramo_km': distanciaTramoKm,
    'duracion_tramo_min': duracionTramoMin,
    'hora_estimada_llegada': horaEstimada?.toIso8601String(),
    'hora_real_recoleccion': horaReal?.toIso8601String(),
    'observaciones': observaciones,
    'punto': <String, Object?>{
      'id': puntoId,
      'nombre': nombre,
      'direccion': direccion,
      'latitud': ubicacion.latitud,
      'longitud': ubicacion.longitud,
    },
  };
}

/// `seleccion` de una ruta que elige sus puntos al conocerse el origen.
class SeleccionRuta {
  const SeleccionRuta({required this.criterio, required this.cantidad});

  static SeleccionRuta? fromJson(Object? json) {
    if (json case {
      'criterio': final String criterio,
      'cantidad': final int cantidad,
    }) {
      return SeleccionRuta(
        criterio: Criterio.fromApi(criterio)?.etiqueta ?? criterio,
        cantidad: cantidad,
      );
    }
    return null;
  }

  /// Nombre visible del criterio.
  final String criterio;
  final int cantidad;
}

/// Ruta del día asignada al chofer (`GET /api/v1/chofer/ruta-activa`).
class RutaActiva {
  const RutaActiva({
    required this.id,
    required this.fechaProgramada,
    required this.estado,
    required this.paradas,
    this.camionId,
    this.camionPatente,
    this.choferId,
    this.choferNombre,
    this.puntosIncluidos,
    this.distanciaKm,
    this.duracionMin,
    this.totalPuntosEvaluados = 0,
    this.puntosExcluidos = 0,
    this.encodedPolyline,
    this.motivoCancelacion,
    this.origen,
    this.destino,
    this.seleccion,
    this.avisoSeleccion,
  });

  factory RutaActiva.fromJson(Map<String, dynamic> json) {
    final camion = json['camion'] as Map<String, dynamic>?;
    final chofer = json['chofer'] as Map<String, dynamic>?;
    final paradas =
        (json['paradas'] as List<dynamic>? ?? <dynamic>[])
            .map((Object? e) => Parada.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((Parada a, Parada b) => a.orden.compareTo(b.orden));
    return RutaActiva(
      id: json['id'] as int,
      fechaProgramada: json['fecha_programada'] as String,
      estado: EstadoRuta.fromApi(json['estado'] as String?),
      paradas: paradas,
      camionId: camion?['id'] as int?,
      camionPatente: camion?['patente'] as String?,
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
      puntosIncluidos: json['puntos_incluidos_count'] as int?,
      distanciaKm: json['distancia_estimada_km'] == null
          ? null
          : _decimal(json['distancia_estimada_km']),
      duracionMin: json['duracion_estimada_min'] as int?,
      totalPuntosEvaluados: (json['total_puntos_evaluados'] as int?) ?? 0,
      puntosExcluidos: (json['puntos_excluidos_count'] as int?) ?? 0,
      encodedPolyline: json['encoded_polyline'] as String?,
      motivoCancelacion: json['motivo_cancelacion'] as String?,
      origen: ExtremoRuta.fromJson(json['origen']),
      destino: ExtremoRuta.fromJson(json['destino']),
      seleccion: SeleccionRuta.fromJson(json['seleccion']),
      avisoSeleccion: json['aviso_seleccion'] as String?,
    );
  }

  final int id;
  final String fechaProgramada;
  final EstadoRuta estado;
  final List<Parada> paradas;
  final int? camionId;
  final String? camionPatente;
  final int? choferId;
  final String? choferNombre;

  /// Paradas incluidas según el backend (útil en listados sin `paradas`).
  final int? puntosIncluidos;
  final double? distanciaKm;
  final int? duracionMin;
  final int totalPuntosEvaluados;
  final int puntosExcluidos;
  final String? encodedPolyline;

  /// Motivo que dio el administrador al cancelar la ruta.
  final String? motivoCancelacion;

  /// De dónde sale y dónde termina (`null` en rutas antiguas).
  final ExtremoRuta? origen;
  final ExtremoRuta? destino;

  /// Cómo elegirá sus puntos una ruta creada sin ellos, y el aviso si
  /// faltaron.
  final SeleccionRuta? seleccion;
  final String? avisoSeleccion;

  int get recolectadas => paradas.where((Parada p) => p.recolectada).length;

  /// Cantidad de paradas: las del detalle o, en listados, el conteo del backend.
  int get totalParadas =>
      paradas.isNotEmpty ? paradas.length : (puntosIncluidos ?? 0);

  /// Primera parada pendiente según el orden de la ruta (null si no quedan).
  Parada? get siguienteParada {
    for (final Parada p in paradas) {
      if (p.estado == EstadoParada.pendiente) {
        return p;
      }
    }
    return null;
  }

  /// Porcentaje de puntos evaluados que se excluyeron por no estar listos.
  double get porcentajeExcluidos => totalPuntosEvaluados == 0
      ? 0
      : puntosExcluidos / totalPuntosEvaluados * 100;

  RutaActiva copyWith({EstadoRuta? estado, List<Parada>? paradas}) {
    return RutaActiva(
      id: id,
      fechaProgramada: fechaProgramada,
      estado: estado ?? this.estado,
      paradas: paradas ?? this.paradas,
      camionId: camionId,
      camionPatente: camionPatente,
      choferId: choferId,
      choferNombre: choferNombre,
      puntosIncluidos: puntosIncluidos,
      distanciaKm: distanciaKm,
      duracionMin: duracionMin,
      totalPuntosEvaluados: totalPuntosEvaluados,
      puntosExcluidos: puntosExcluidos,
      encodedPolyline: encodedPolyline,
      motivoCancelacion: motivoCancelacion,
      origen: origen,
      destino: destino,
      seleccion: seleccion,
      avisoSeleccion: avisoSeleccion,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'fecha_programada': fechaProgramada,
    'estado': estado.api,
    'camion': camionId == null
        ? null
        : <String, Object?>{'id': camionId, 'patente': camionPatente},
    'chofer': choferId == null
        ? null
        : <String, Object?>{'id': choferId, 'nombre': choferNombre},
    'puntos_incluidos_count': puntosIncluidos,
    'distancia_estimada_km': distanciaKm,
    'duracion_estimada_min': duracionMin,
    'total_puntos_evaluados': totalPuntosEvaluados,
    'puntos_excluidos_count': puntosExcluidos,
    'encoded_polyline': encodedPolyline,
    'motivo_cancelacion': motivoCancelacion,
    'origen': origen?.toJson(),
    'destino': destino?.toJson(),
    'paradas': paradas.map((Parada p) => p.toJson()).toList(),
  };
}

/// Aviso de una ruta que el administrador canceló (`cancelada` en
/// `GET /chofer/ruta-activa`, vigente 24 h).
class RutaCancelada {
  const RutaCancelada({required this.id, this.motivo, this.canceladaEn});

  factory RutaCancelada.fromJson(Map<String, dynamic> json) => RutaCancelada(
    id: json['id'] as int,
    motivo: json['motivo'] as String?,
    canceladaEn: _fecha(json['cancelada_en']),
  );

  final int id;
  final String? motivo;
  final DateTime? canceladaEn;
}
