/// Notificación persistida en el backend dirigida al chofer autenticado.
class NotificacionChofer {
  const NotificacionChofer({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    required this.leida,
    this.leidaEn,
    this.createdAt,
  });

  factory NotificacionChofer.fromJson(Map<String, dynamic> json) {
    final leidaRaw = json['leida_en'];
    final creadaRaw = json['created_at'];
    return NotificacionChofer(
      id: json['id'] as int,
      tipo: (json['tipo'] as String?) ?? '',
      titulo: (json['titulo'] as String?) ?? '',
      mensaje: (json['mensaje'] as String?) ?? '',
      leida: (json['leida'] as bool?) ?? (leidaRaw != null),
      leidaEn: leidaRaw is String && leidaRaw.isNotEmpty
          ? DateTime.tryParse(leidaRaw)
          : null,
      createdAt: creadaRaw is String && creadaRaw.isNotEmpty
          ? DateTime.tryParse(creadaRaw)
          : null,
    );
  }

  final int id;
  final String tipo;
  final String titulo;
  final String mensaje;
  final bool leida;
  final DateTime? leidaEn;
  final DateTime? createdAt;
}

/// Estado del panel de notificaciones del chofer.
class NotificacionesChoferEstado {
  const NotificacionesChoferEstado({
    required this.notificaciones,
    required this.noLeidasCount,
  });

  const NotificacionesChoferEstado.vacias()
    : notificaciones = const <NotificacionChofer>[],
      noLeidasCount = 0;

  final List<NotificacionChofer> notificaciones;
  final int noLeidasCount;
}
