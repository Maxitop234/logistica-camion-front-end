import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dispositivos_repository.dart';
import '../domain/dispositivo.dart';

/// Cada cuánto se refresca la lista de sensores mientras la pantalla está abierta.
final intervaloListaSensoresProvider = Provider<Duration>(
  (Ref ref) => const Duration(seconds: 20),
);

/// Cada cuánto se refresca la lectura en vivo del detalle de un sensor.
final intervaloLecturaEnVivoProvider = Provider<Duration>(
  (Ref ref) => const Duration(seconds: 5),
);

/// Sensores del administrador (`GET /api/v1/dispositivos`), refrescados solos.
final dispositivosProvider =
    AsyncNotifierProvider.autoDispose<DispositivosNotifier, List<Dispositivo>>(
      DispositivosNotifier.new,
    );

class DispositivosNotifier extends AsyncNotifier<List<Dispositivo>> {
  @override
  Future<List<Dispositivo>> build() {
    final timer = Timer.periodic(
      ref.watch(intervaloListaSensoresProvider),
      (_) => unawaited(_refrescarEnSilencio()),
    );
    ref.onDispose(timer.cancel);
    return ref.watch(dispositivosRepositoryProvider).listar();
  }

  Future<void> _refrescarEnSilencio() async {
    try {
      final lista = await ref.read(dispositivosRepositoryProvider).listar();
      if (ref.mounted) {
        state = AsyncData<List<Dispositivo>>(lista);
      }
    } on Object {
      // El siguiente ciclo reintenta; no se pisa la lista que ya se muestra.
    }
  }

  /// Aprueba un sensor anunciado y lo asigna a un punto (existente o nuevo).
  Future<Dispositivo> aprobar({
    required String codigoHardware,
    required String codigoVinculacion,
    int? puntoId,
    Map<String, Object?>? punto,
  }) async {
    final d = await ref
        .read(dispositivosRepositoryProvider)
        .aprobar(
          codigoHardware: codigoHardware,
          codigoVinculacion: codigoVinculacion,
          puntoId: puntoId,
          punto: punto,
        );
    ref.invalidateSelf();
    return d;
  }

  /// Solo demo: completa las lecturas de los sensores simulados.
  Future<int> completarSimulador() async {
    final enviadas = await ref
        .read(dispositivosRepositoryProvider)
        .completarSimulador();
    ref.invalidateSelf();
    return enviadas;
  }
}

/// Detalle de un sensor con su historial corto; se refresca cada pocos
/// segundos mientras el detalle está abierto ("lectura en vivo").
final dispositivoDetalleProvider = AsyncNotifierProvider.autoDispose
    .family<DispositivoDetalleNotifier, Dispositivo, int>(
      DispositivoDetalleNotifier.new,
    );

class DispositivoDetalleNotifier extends AsyncNotifier<Dispositivo> {
  DispositivoDetalleNotifier(this.id);

  final int id;

  @override
  Future<Dispositivo> build() {
    final timer = Timer.periodic(
      ref.watch(intervaloLecturaEnVivoProvider),
      (_) => unawaited(_refrescarEnSilencio()),
    );
    ref.onDispose(timer.cancel);
    return ref.watch(dispositivosRepositoryProvider).detalle(id);
  }

  Future<void> _refrescarEnSilencio() async {
    try {
      final d = await ref.read(dispositivosRepositoryProvider).detalle(id);
      if (ref.mounted) {
        state = AsyncData<Dispositivo>(d);
      }
    } on Object {
      // Se conserva la última lectura mostrada.
    }
  }

  void _aplicar(Dispositivo d) {
    state = AsyncData<Dispositivo>(d);
    ref.invalidate(dispositivosProvider);
  }

  /// Usa la última lectura como contenedor vacío (0 %).
  Future<void> calibrarVacio() async => _aplicar(
    await ref.read(dispositivosRepositoryProvider).accion(id, 'calibrar-vacio'),
  );

  /// Cambia altura, distancia de lleno, intervalo o tipo de sensor.
  Future<void> actualizar(Map<String, Object?> datos) async => _aplicar(
    await ref.read(dispositivosRepositoryProvider).actualizar(id, datos),
  );

  /// Acciones sin cuerpo: `desvincular`, `desactivar`, `reactivar`, `rotar-token`.
  Future<void> ejecutar(String accion) async => _aplicar(
    await ref.read(dispositivosRepositoryProvider).accion(id, accion),
  );

  Future<void> mover(int puntoId) async => _aplicar(
    await ref
        .read(dispositivosRepositoryProvider)
        .accion(id, 'mover', cuerpo: <String, Object?>{'punto_id': puntoId}),
  );
}
