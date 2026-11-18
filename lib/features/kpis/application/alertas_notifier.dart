import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../rutas/data/rutas_repository.dart';
import '../data/alertas_repository.dart';
import '../domain/alerta_kpi.dart';
import '../domain/kpi_dashboard.dart';
import 'kpis_notifier.dart';

/// Claves en SharedPreferences (preferencias de cada usuario en su equipo).
const String alertasVisiblesKey = 'kpi_alertas_visible';
const String alertasRevisadasKey = 'kpi_alertas_revisadas';

final alertasVisiblesProvider = NotifierProvider<AlertasVisiblesNotifier, bool>(
  AlertasVisiblesNotifier.new,
);

/// Si el panel de alertas se muestra en el tablero (por defecto, sí).
class AlertasVisiblesNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(alertasVisiblesKey) ?? true;

  void alternar() {
    state = !state;
    unawaited(
      ref.read(sharedPreferencesProvider).setBool(alertasVisiblesKey, state),
    );
  }
}

final alertasRevisadasProvider =
    NotifierProvider<AlertasRevisadasNotifier, Set<String>>(
      AlertasRevisadasNotifier.new,
    );

/// Alertas que el administrador marcó como revisadas (se ocultan del panel).
class AlertasRevisadasNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() =>
      (ref
                  .watch(sharedPreferencesProvider)
                  .getStringList(alertasRevisadasKey) ??
              const <String>[])
          .toSet();

  void marcar(String id) => _guardar(<String>{...state, id});

  void restaurarTodas() => _guardar(<String>{});

  void _guardar(Set<String> ids) {
    state = ids;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setStringList(alertasRevisadasKey, ids.toList()..sort()),
    );
  }
}

final alertasProvider =
    AsyncNotifierProvider.autoDispose<
      AlertasNotifier,
      ConOrigen<List<AlertaKpi>>
    >(AlertasNotifier.new);

/// Alertas del periodo elegido en el tablero. Solo se consultan mientras el
/// panel está visible (el panel es quien escucha este provider).
class AlertasNotifier extends AsyncNotifier<ConOrigen<List<AlertaKpi>>> {
  @override
  Future<ConOrigen<List<AlertaKpi>>> build() {
    // Las alertas dependen solo del rango de fechas, no de la agrupación.
    ref.watch(
      filtroKpiProvider.select((FiltroKpi f) => (f.fechaInicio, f.fechaFin)),
    );
    return ref
        .watch(alertasRepositoryProvider)
        .listar(ref.read(filtroKpiProvider));
  }
}
