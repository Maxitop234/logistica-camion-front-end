import '../../licencia/domain/licencia_chofer.dart';

/// Solicitud de reactivación enviada por un chofer desactivado.
class SolicitudReactivacionChofer {
  const SolicitudReactivacionChofer({
    required this.id,
    required this.cicloDesactivacion,
    required this.motivo,
    required this.estado,
    this.motivoDesactivacion,
    this.createdAt,
    this.resueltaEn,
    this.motivoRechazo,
    this.resueltaPor,
    this.choferId,
    this.choferNombre,
    this.choferEmail,
    this.choferLicenciaClase,
    this.choferIsActive,
  });

  factory SolicitudReactivacionChofer.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer'] as Map<String, dynamic>?;
    final resueltaPor = json['resuelta_por'] as Map<String, dynamic>?;
    return SolicitudReactivacionChofer(
      id: json['id'] as int,
      cicloDesactivacion: (json['ciclo_desactivacion'] as int?) ?? 1,
      motivoDesactivacion: json['motivo_desactivacion'] as String?,
      motivo: (json['motivo'] as String?) ?? '',
      estado: (json['estado'] as String?) ?? 'pendiente',
      createdAt: _parseFecha(json['created_at']),
      resueltaEn: _parseFecha(json['resuelta_en']),
      motivoRechazo: json['motivo_rechazo'] as String?,
      resueltaPor: resueltaPor == null
          ? null
          : UsuarioResumen.fromJson(resueltaPor),
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
      choferEmail: chofer?['email'] as String?,
      choferLicenciaClase: chofer?['licencia_clase'] as String?,
      choferIsActive: chofer?['is_active'] as bool?,
    );
  }

  final int id;
  final int cicloDesactivacion;
  final String? motivoDesactivacion;
  final String motivo;
  final String estado;
  final DateTime? createdAt;
  final DateTime? resueltaEn;
  final String? motivoRechazo;
  final UsuarioResumen? resueltaPor;
  final int? choferId;
  final String? choferNombre;
  final String? choferEmail;
  final String? choferLicenciaClase;
  final bool? choferIsActive;

  bool get esPendiente => estado == 'pendiente';
  bool get esAprobada => estado == 'aprobada';
  bool get esRechazada => estado == 'rechazada';

  String get etiquetaEstado => switch (estado) {
    'aprobada' => 'Aprobada',
    'rechazada' => 'Rechazada',
    _ => 'Pendiente de revisión',
  };
}

/// Estado de cuenta restringido del chofer autenticado.
class EstadoCuentaChofer {
  const EstadoCuentaChofer({
    required this.isActive,
    this.motivoDesactivacion,
    this.desactivadoEn,
    this.puedeSolicitarReactivacion = false,
    this.solicitudReactivacion,
  });

  factory EstadoCuentaChofer.fromJson(Map<String, dynamic> json) {
    final sol = json['solicitud_reactivacion'] as Map<String, dynamic>?;
    final isActive = (json['is_active'] as bool?) ?? false;
    return EstadoCuentaChofer(
      isActive: isActive,
      motivoDesactivacion: json['motivo_desactivacion'] as String?,
      desactivadoEn: _parseFecha(json['desactivado_en']),
      puedeSolicitarReactivacion:
          (json['puede_solicitar_reactivacion'] as bool?) ??
          (!isActive && sol == null),
      solicitudReactivacion: sol == null
          ? null
          : SolicitudReactivacionChofer.fromJson(sol),
    );
  }

  final bool isActive;
  final String? motivoDesactivacion;
  final DateTime? desactivadoEn;
  final bool puedeSolicitarReactivacion;
  final SolicitudReactivacionChofer? solicitudReactivacion;
}

class NotificacionesReactivacion {
  const NotificacionesReactivacion({
    required this.solicitudes,
    required this.pendientesCount,
  });

  const NotificacionesReactivacion.vacias()
    : solicitudes = const <SolicitudReactivacionChofer>[],
      pendientesCount = 0;

  final List<SolicitudReactivacionChofer> solicitudes;
  final int pendientesCount;
}

DateTime? _parseFecha(Object? value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;
