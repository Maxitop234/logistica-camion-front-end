import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../flota/data/flota_repository.dart';
import '../../flota/domain/flota_en_vivo.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../data/desvios_repository.dart';
import '../domain/desvio.dart';
import '../domain/seguimiento.dart';

/// Desvíos del chofer pendientes de revisión.
final desviosChoferProvider = FutureProvider.autoDispose<List<DesvioRuta>>(
  (Ref ref) => ref.watch(desviosRepositoryProvider).pendientesDelChofer(),
);

/// Umbral elegido en el reporte de calles problemáticas (null = el del servidor).
final umbralCallesProvider = NotifierProvider<UmbralCallesNotifier, int>(
  UmbralCallesNotifier.new,
);

class UmbralCallesNotifier extends Notifier<int> {
  @override
  int build() => 3;

  void cambiar(int valor) => state = valor;
}

final callesProblematicasProvider =
    FutureProvider.autoDispose<List<CalleProblematica>>(
      (Ref ref) => ref
          .watch(desviosRepositoryProvider)
          .callesProblematicas(umbral: ref.watch(umbralCallesProvider)),
    );

/// Traza real y desvíos de una ruta para el detalle del administrador. Si la
/// ruta está en curso se vuelve a consultar con el intervalo de la flota.
class SeguimientoRuta {
  const SeguimientoRuta({
    required this.traza,
    required this.desvios,
    required this.noSeguidos,
  });

  final TrazaRuta traza;
  final List<DesvioRuta> desvios;

  /// Partes de la ruta planificada que la traza real no recorrió.
  final List<List<GeoPunto>> noSeguidos;

  bool get hayTraza => traza.puntosReales.length >= 2;
}

final seguimientoRutaProvider = FutureProvider.autoDispose
    .family<SeguimientoRuta, ({int rutaId, bool enCurso})>((
      Ref ref,
      ({int rutaId, bool enCurso}) p,
    ) async {
      if (p.enCurso) {
        final intervalo = ref.watch(intervaloPollingFlotaProvider);
        if (intervalo != null) {
          final timer = Timer(intervalo, ref.invalidateSelf);
          ref.onDispose(timer.cancel);
        }
      }
      final traza = await ref
          .watch(flotaRepositoryProvider)
          .obtenerTraza(p.rutaId);
      final desvios = await ref
          .watch(desviosRepositoryProvider)
          .deRuta(p.rutaId);
      return SeguimientoRuta(
        traza: traza,
        desvios: desvios,
        noSeguidos: tramosNoSeguidos(
          traza.puntosPlanificados,
          traza.puntosReales,
        ),
      );
    });
