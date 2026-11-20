import '../../choferes/domain/chofer.dart';

/// Datos resumidos de un usuario (p. ej. administrador que verificó o resolvió).
class UsuarioResumen {
  const UsuarioResumen({
    required this.id,
    required this.nombre,
    required this.email,
  });

  factory UsuarioResumen.fromJson(Map<String, dynamic> json) => UsuarioResumen(
    id: json['id'] as int,
    nombre: (json['nombre'] as String?) ?? '',
    email: (json['email'] as String?) ?? '',
  );

  final int id;
  final String nombre;
  final String email;
}

/// Solicitud de un chofer para habilitar el borrado de su PDF de licencia.
class SolicitudBorradoLicencia {
  const SolicitudBorradoLicencia({
    required this.id,
    required this.motivo,
    required this.estado,
    this.createdAt,
    this.resueltaEn,
    this.respuestaAdmin,
    this.resueltaPor,
    this.choferId,
    this.choferNombre,
    this.choferEmail,
    this.choferLicenciaClase,
    this.choferLicenciaEstado,
    this.choferTieneArchivo = false,
  });

  factory SolicitudBorradoLicencia.fromJson(Map<String, dynamic> json) {
    final chofer = json['chofer'] as Map<String, dynamic>?;
    final resueltaPor = json['resuelta_por'] as Map<String, dynamic>?;
    return SolicitudBorradoLicencia(
      id: json['id'] as int,
      motivo: (json['motivo'] as String?) ?? '',
      estado: (json['estado'] as String?) ?? 'pendiente',
      createdAt: _parseFecha(json['created_at']),
      resueltaEn: _parseFecha(json['resuelta_en']),
      respuestaAdmin: json['respuesta_admin'] as String?,
      resueltaPor: resueltaPor == null
          ? null
          : UsuarioResumen.fromJson(resueltaPor),
      choferId: chofer?['id'] as int?,
      choferNombre: chofer?['nombre'] as String?,
      choferEmail: chofer?['email'] as String?,
      choferLicenciaClase: chofer?['licencia_clase'] as String?,
      choferLicenciaEstado: chofer?['licencia_estado'] as String?,
      choferTieneArchivo: (chofer?['tiene_archivo'] as bool?) ?? false,
    );
  }

  final int id;
  final String motivo;
  final String estado;
  final DateTime? createdAt;
  final DateTime? resueltaEn;
  final String? respuestaAdmin;
  final UsuarioResumen? resueltaPor;
  final int? choferId;
  final String? choferNombre;
  final String? choferEmail;
  final String? choferLicenciaClase;
  final String? choferLicenciaEstado;
  final bool choferTieneArchivo;

  bool get esPendiente => estado == 'pendiente';
  bool get esAprobada => estado == 'aprobada';
  bool get esRechazada => estado == 'rechazada';

  String get etiquetaEstado => switch (estado) {
    'aprobada' => 'Aprobada',
    'rechazada' => 'Rechazada',
    _ => 'Pendiente',
  };
}

/// Estado de verificación de la Hoja de Vida del Conductor de un chofer.
class LicenciaChofer {
  const LicenciaChofer({
    required this.estado,
    required this.tieneArchivo,
    this.archivoNombre,
    this.subidaEn,
    this.verificadaEn,
    this.verificadaPor,
    this.motivoRechazo,
    this.rechazadaEn,
    this.rechazadaPor,
    this.borradoHabilitado = false,
    this.puedeSubir = true,
    this.bloqueada = false,
    this.ultimaSolicitud,
  });

  const LicenciaChofer.pendienteSinArchivo()
    : estado = 'pendiente',
      tieneArchivo = false,
      archivoNombre = null,
      subidaEn = null,
      verificadaEn = null,
      verificadaPor = null,
      motivoRechazo = null,
      rechazadaEn = null,
      rechazadaPor = null,
      borradoHabilitado = false,
      puedeSubir = true,
      bloqueada = false,
      ultimaSolicitud = null;

  factory LicenciaChofer.fromJson(Map<String, dynamic> json) {
    final verificadaPor = json['verificada_por'] as Map<String, dynamic>?;
    final rechazadaPor = json['rechazada_por'] as Map<String, dynamic>?;
    final ultima = json['ultima_solicitud'] as Map<String, dynamic>?;
    final tieneArchivo = (json['tiene_archivo'] as bool?) ?? false;
    final estado = (json['estado'] as String?) ?? 'pendiente';
    final borradoHabilitado = (json['borrado_habilitado'] as bool?) ?? false;
    return LicenciaChofer(
      estado: estado,
      tieneArchivo: tieneArchivo,
      archivoNombre: json['archivo_nombre'] as String?,
      subidaEn: _parseFecha(json['subida_en']),
      verificadaEn: _parseFecha(json['verificada_en']),
      verificadaPor: verificadaPor == null
          ? null
          : UsuarioResumen.fromJson(verificadaPor),
      motivoRechazo: json['motivo_rechazo'] as String?,
      rechazadaEn: _parseFecha(json['rechazada_en']),
      rechazadaPor: rechazadaPor == null
          ? null
          : UsuarioResumen.fromJson(rechazadaPor),
      borradoHabilitado: borradoHabilitado,
      puedeSubir:
          (json['puede_subir'] as bool?) ??
          (!tieneArchivo && estado != 'verificada'),
      bloqueada:
          (json['bloqueada'] as bool?) ?? (tieneArchivo && !borradoHabilitado),
      ultimaSolicitud: ultima == null
          ? null
          : SolicitudBorradoLicencia.fromJson(ultima),
    );
  }

  final String estado;
  final bool tieneArchivo;
  final String? archivoNombre;
  final DateTime? subidaEn;
  final DateTime? verificadaEn;
  final UsuarioResumen? verificadaPor;
  final String? motivoRechazo;
  final DateTime? rechazadaEn;
  final UsuarioResumen? rechazadaPor;
  final bool borradoHabilitado;
  final bool puedeSubir;
  final bool bloqueada;
  final SolicitudBorradoLicencia? ultimaSolicitud;

  bool get esVerificada => estado == 'verificada';

  bool get esRechazada => estado == 'rechazada';

  bool get esEnRevision => !esVerificada && !esRechazada && tieneArchivo;

  bool get esSinPdf => !esVerificada && !esRechazada && !tieneArchivo;

  bool get tieneSolicitudPendiente => ultimaSolicitud?.esPendiente ?? false;

  String get etiquetaCorta {
    if (esVerificada) {
      return 'Verificada';
    }
    if (esRechazada) {
      return 'Rechazada';
    }
    if (tieneArchivo) {
      return 'En revisión';
    }
    return 'Sin PDF';
  }
}

/// Lista de solicitudes de borrado de licencia y PDFs pendientes de revisión
/// para el panel de notificaciones del administrador.
class NotificacionesLicencia {
  const NotificacionesLicencia({
    required this.solicitudes,
    required this.pendientesCount,
    this.pendientesRevision = const <Chofer>[],
    this.pendientesRevisionCount = 0,
  });

  const NotificacionesLicencia.vacias()
    : solicitudes = const <SolicitudBorradoLicencia>[],
      pendientesCount = 0,
      pendientesRevision = const <Chofer>[],
      pendientesRevisionCount = 0;

  final List<SolicitudBorradoLicencia> solicitudes;
  final int pendientesCount;
  final List<Chofer> pendientesRevision;
  final int pendientesRevisionCount;

  int get totalPendientesCount => pendientesCount + pendientesRevisionCount;
}

DateTime? _parseFecha(Object? value) =>
    value is String && value.isNotEmpty ? DateTime.tryParse(value) : null;

/// Formatea una fecha y hora local en `DD-MM-AAAA HH:MM`.
String fechaHoraLocal(DateTime fecha) {
  final l = fecha.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(l.day)}-${dos(l.month)}-${l.year} ${dos(l.hour)}:${dos(l.minute)}';
}
