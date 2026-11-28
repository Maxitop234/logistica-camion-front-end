import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../domain/ruta_activa.dart';
import 'rutas_notifier.dart';

const String _claveVistos = 'avisos_rutas_vistos';

/// Rutas pendientes que el GPS del chofer generó en las últimas 24 h.
class AvisosRutas {
  const AvisosRutas({
    this.rutas = const <RutaActiva>[],
    this.nuevas = const <int>{},
  });

  final List<RutaActiva> rutas;

  /// Ids que el administrador aún no ha visto.
  final Set<int> nuevas;
}

final avisosRutasProvider =
    AsyncNotifierProvider.autoDispose<AvisosRutasNotifier, AvisosRutas>(
      AvisosRutasNotifier.new,
    );

class AvisosRutasNotifier extends AsyncNotifier<AvisosRutas> {
  @override
  Future<AvisosRutas> build() async {
    final intervalo = ref.watch(intervaloPollingFlotaProvider);
    if (intervalo != null) {
      final espera = Timer(intervalo, ref.invalidateSelf);
      ref.onDispose(espera.cancel);
    }
    List<RutaActiva> rutas = const <RutaActiva>[];
    try {
      final json = await ref
          .watch(apiClientProvider)
          .send('GET', '/rutas/avisos');
      if (json case {'data': final List<dynamic> data}) {
        rutas = <RutaActiva>[
          for (final Object? r in data)
            if (r is Map<String, dynamic>) RutaActiva.fromJson(r),
        ];
      }
    } on ApiException {
      // Sin avisos: las rutas se siguen viendo en su sección.
      return const AvisosRutas();
    }
    final vistos = _vistos();
    final nuevas = <int>{
      for (final RutaActiva r in rutas)
        if (!vistos.contains('${r.id}')) r.id,
    };
    final antes = state.value?.nuevas ?? const <int>{};
    if (state.hasValue && nuevas.difference(antes).isNotEmpty) {
      ref.invalidate(rutasProvider);
    }
    return AvisosRutas(rutas: rutas, nuevas: nuevas);
  }

  Set<String> _vistos() =>
      ref
          .read(sharedPreferencesProvider)
          .getStringList(_claveVistos)
          ?.toSet() ??
      <String>{};

  Future<void> marcarVistos() async {
    final actual = state.value;
    if (actual == null || actual.nuevas.isEmpty) {
      return;
    }
    await ref.read(sharedPreferencesProvider).setStringList(
      _claveVistos,
      <String>[for (final RutaActiva r in actual.rutas) '${r.id}'],
    );
    if (ref.mounted) {
      state = AsyncData<AvisosRutas>(AvisosRutas(rutas: actual.rutas));
    }
  }
}
