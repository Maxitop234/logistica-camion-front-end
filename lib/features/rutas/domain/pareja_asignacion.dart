import '../../camiones/domain/camion.dart';
import '../../choferes/domain/chofer.dart';

/// Qué se elige primero al armar la pareja chofer-camión de una ruta.
enum ModoSeleccion { chofer, camion }

/// Opciones y valores resultantes del selector chofer/camión.
///
/// Reglas: solo se ofrecen camiones `disponible` y choferes activos y
/// disponibles; quien ya tiene pareja la trae bloqueada; quien no la tiene
/// solo puede combinarse con un recurso libre.
class ParejaAsignacion {
  const ParejaAsignacion._({
    required this.choferes,
    required this.camiones,
    this.choferId,
    this.camionId,
    this.bloqueado = false,
  });

  /// Calcula el estado del selector. Siempre se recalcula completo a partir de
  /// [modo] y [principalId]; el segundo campo nunca conserva valores viejos.
  factory ParejaAsignacion.calcular({
    required List<Camion> camiones,
    required List<Chofer> choferes,
    required ModoSeleccion modo,
    int? principalId,
    int? secundarioId,
  }) {
    final camionesOk = <Camion>[
      for (final Camion c in camiones)
        if (c.estadoOperativo == 'disponible') c,
    ];
    final choferesOk = <Chofer>[
      for (final Chofer c in choferes)
        if (c.isActive && c.disponible) c,
    ];
    bool camionUtil(Camion c) =>
        c.choferId == null || choferesOk.any((Chofer h) => h.id == c.choferId);
    bool choferUtil(Chofer h) =>
        h.camionId == null || camionesOk.any((Camion c) => c.id == h.camionId);

    if (modo == ModoSeleccion.chofer) {
      final principales = choferesOk.where(choferUtil).toList();
      final elegido = principales
          .where((Chofer h) => h.id == principalId)
          .firstOrNull;
      if (elegido == null) {
        return ParejaAsignacion._(
          choferes: principales,
          camiones: const <Camion>[],
        );
      }
      final propio = elegido.camionId;
      if (propio != null) {
        return ParejaAsignacion._(
          choferes: principales,
          camiones: camionesOk.where((Camion c) => c.id == propio).toList(),
          choferId: elegido.id,
          camionId: propio,
          bloqueado: true,
        );
      }
      final libres = camionesOk
          .where((Camion c) => c.choferId == null)
          .toList();
      return ParejaAsignacion._(
        choferes: principales,
        camiones: libres,
        choferId: elegido.id,
        camionId: libres.any((Camion c) => c.id == secundarioId)
            ? secundarioId
            : null,
      );
    }

    final principales = camionesOk.where(camionUtil).toList();
    final elegido = principales
        .where((Camion c) => c.id == principalId)
        .firstOrNull;
    if (elegido == null) {
      return ParejaAsignacion._(
        choferes: const <Chofer>[],
        camiones: principales,
      );
    }
    final propio = elegido.choferId;
    if (propio != null) {
      return ParejaAsignacion._(
        choferes: choferesOk.where((Chofer h) => h.id == propio).toList(),
        camiones: principales,
        camionId: elegido.id,
        choferId: propio,
        bloqueado: true,
      );
    }
    final libres = choferesOk.where((Chofer h) => h.camionId == null).toList();
    return ParejaAsignacion._(
      choferes: libres,
      camiones: principales,
      camionId: elegido.id,
      choferId: libres.any((Chofer h) => h.id == secundarioId)
          ? secundarioId
          : null,
    );
  }

  /// Choferes que se pueden mostrar en su campo.
  final List<Chofer> choferes;

  /// Camiones que se pueden mostrar en su campo.
  final List<Camion> camiones;
  final int? choferId;
  final int? camionId;

  /// `true` si el campo secundario viene fijado por la pareja existente.
  final bool bloqueado;

  /// Hay pareja completa y válida para generar la ruta.
  bool get completa => choferId != null && camionId != null;
}
