import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../choferes/domain/chofer.dart';
import '../domain/licencia_chofer.dart';

/// Repositorio REST para la verificación de licencias y solicitudes de borrado.
class LicenciaRepository {
  const LicenciaRepository(this._api);

  final ApiClient _api;

  Future<LicenciaChofer> miLicencia() async {
    final json =
        await _api.send('GET', '/chofer/licencia') as Map<String, dynamic>;
    return LicenciaChofer.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<LicenciaChofer> subirPdf({
    required String nombre,
    required Uint8List bytes,
  }) async {
    final json = await _api.uploadFile(
      '/chofer/licencia',
      field: 'archivo',
      filename: nombre,
      bytes: bytes,
    ) as Map<String, dynamic>;
    return LicenciaChofer.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<ArchivoDescargado> descargarMiPdf() =>
      _api.download('/chofer/licencia/archivo');

  Future<SolicitudBorradoLicencia> solicitarBorrado(String motivo) async {
    final json = await _api.send(
      'POST',
      '/chofer/licencia/solicitud-borrado',
      body: <String, Object?>{'motivo': motivo},
    ) as Map<String, dynamic>;
    return SolicitudBorradoLicencia.fromJson(
      json['data'] as Map<String, dynamic>,
    );
  }

  Future<LicenciaChofer> eliminarMiPdf() async {
    final json =
        await _api.send('DELETE', '/chofer/licencia') as Map<String, dynamic>;
    return LicenciaChofer.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<ArchivoDescargado> descargarPdfChofer(int choferId) =>
      _api.download('/choferes/$choferId/licencia/archivo');

  Future<void> verificarChofer(int choferId, {required String licenciaClase}) =>
      _api.send(
        'POST',
        '/choferes/$choferId/licencia/verificar',
        body: <String, Object?>{'licencia_clase': licenciaClase},
      );

  Future<void> desverificarChofer(int choferId) =>
      _api.send('POST', '/choferes/$choferId/licencia/desverificar');

  Future<void> rechazarChofer(int choferId, {required String motivo}) =>
      _api.send(
        'POST',
        '/choferes/$choferId/licencia/rechazar',
        body: <String, Object?>{'motivo': motivo},
      );

  Future<void> destrabarChofer(int choferId) =>
      _api.send('DELETE', '/choferes/$choferId/licencia');

  Future<NotificacionesLicencia> listarNotificaciones() async {
    final json = await _api.send('GET', '/notificaciones/licencias');
    if (json is! Map<String, dynamic>) {
      return const NotificacionesLicencia.vacias();
    }
    final items = (json['data'] as List<dynamic>? ?? const <dynamic>[])
        .where(
          (Object? e) => e is Map<String, dynamic> && e['motivo'] is String,
        )
        .map(
          (Object? e) =>
              SolicitudBorradoLicencia.fromJson(e as Map<String, dynamic>),
        )
        .toList();
    final revision =
        (json['pendientes_revision'] as List<dynamic>? ?? const <dynamic>[])
            .where(
              (Object? e) =>
                  e is Map<String, dynamic> &&
                  e['id'] is int &&
                  e['nombre'] is String,
            )
            .map((Object? e) => Chofer.fromJson(e as Map<String, dynamic>))
            .toList();
    final meta = json['meta'] as Map<String, dynamic>?;
    final pendientes =
        (meta?['pendientes_count'] as int?) ??
        items.where((SolicitudBorradoLicencia s) => s.esPendiente).length;
    final pendientesRevisionCount =
        (meta?['pendientes_revision_count'] as int?) ?? revision.length;
    return NotificacionesLicencia(
      solicitudes: items,
      pendientesCount: pendientes,
      pendientesRevision: revision,
      pendientesRevisionCount: pendientesRevisionCount,
    );
  }

  Future<void> aprobarSolicitud(int solicitudId) =>
      _api.send('POST', '/notificaciones/licencias/$solicitudId/aprobar');

  Future<void> rechazarSolicitud(int solicitudId, {String? respuestaAdmin}) =>
      _api.send(
        'POST',
        '/notificaciones/licencias/$solicitudId/rechazar',
        body: <String, Object?>{'respuesta_admin': respuestaAdmin},
      );
}

final licenciaRepositoryProvider = Provider<LicenciaRepository>(
  (Ref ref) => LicenciaRepository(ref.watch(apiClientProvider)),
);
