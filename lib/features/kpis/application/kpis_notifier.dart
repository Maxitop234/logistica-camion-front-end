import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/export/guardar_archivo.dart';
import '../../../core/providers.dart';
import '../../rutas/data/rutas_repository.dart';
import '../data/kpis_repository.dart';
import '../domain/kpi_dashboard.dart';

/// Clave en SharedPreferences con los KPI visibles (códigos separados por
/// coma). Es una preferencia de cada usuario en su dispositivo.
const String kpisVisiblesKey = 'kpis_visibles';

final kpisVisiblesProvider = NotifierProvider<KpisVisiblesNotifier, Set<KpiId>>(
  KpisVisiblesNotifier.new,
);

/// Qué indicadores se muestran en el tablero (por defecto, todos).
class KpisVisiblesNotifier extends Notifier<Set<KpiId>> {
  @override
  Set<KpiId> build() {
    final guardado = ref
        .watch(sharedPreferencesProvider)
        .getString(kpisVisiblesKey);
    if (guardado == null) {
      return KpiId.values.toSet();
    }
    final codigos = guardado.split(',').toSet();
    return <KpiId>{
      for (final KpiId k in KpiId.values)
        if (codigos.contains(k.codigo)) k,
    };
  }

  void alternar(KpiId kpi) {
    final nuevo = <KpiId>{...state};
    if (!nuevo.remove(kpi)) {
      nuevo.add(kpi);
    }
    _guardar(nuevo);
  }

  void mostrarTodos() => _guardar(KpiId.values.toSet());

  void _guardar(Set<KpiId> visibles) {
    state = visibles;
    ref
        .read(sharedPreferencesProvider)
        .setString(
          kpisVisiblesKey,
          // Orden fijo para que el valor guardado sea estable.
          <String>[
            for (final KpiId k in KpiId.values)
              if (visibles.contains(k)) k.codigo,
          ].join(','),
        );
  }
}

final filtroKpiProvider = NotifierProvider<FiltroKpiNotifier, FiltroKpi>(
  FiltroKpiNotifier.new,
);

/// Por defecto: desde el primer día de hace dos meses hasta hoy, por mes.
class FiltroKpiNotifier extends Notifier<FiltroKpi> {
  @override
  FiltroKpi build() {
    final hoy = DateTime.now();
    return FiltroKpi(
      fechaInicio: DateTime(hoy.year, hoy.month - 2),
      fechaFin: DateTime(hoy.year, hoy.month, hoy.day),
      agrupacion: Agrupacion.mes,
    );
  }

  /// Cambia el rango; si queda invertido, mueve la otra fecha.
  void rango({DateTime? inicio, DateTime? fin}) {
    var i = inicio ?? state.fechaInicio;
    var f = fin ?? state.fechaFin;
    if (i.isAfter(f)) {
      if (inicio != null) {
        f = i;
      } else {
        i = f;
      }
    }
    state = state.copyWith(fechaInicio: i, fechaFin: f);
  }

  void agrupacion(Agrupacion a) => state = state.copyWith(agrupacion: a);
}

final kpiDashboardProvider =
    AsyncNotifierProvider.autoDispose<
      KpiDashboardNotifier,
      ConOrigen<KpiDashboard>
    >(KpiDashboardNotifier.new);

class KpiDashboardNotifier extends AsyncNotifier<ConOrigen<KpiDashboard>> {
  @override
  Future<ConOrigen<KpiDashboard>> build() =>
      ref.watch(kpisRepositoryProvider).dashboard(ref.watch(filtroKpiProvider));

  /// Exporta el reporte y lo guarda; devuelve el mensaje para el usuario.
  /// Lanza `ApiException` si falla.
  Future<String> exportar(FormatoReporte formato) async {
    final actual = await future;
    final reporte = await ref
        .read(kpisRepositoryProvider)
        .exportar(ref.read(filtroKpiProvider), formato, actual.datos);
    final mensaje = await ref.read(guardarArchivoProvider)(
      reporte.nombre,
      reporte.bytes,
      reporte.tipo,
    );
    return reporte.generadoLocalmente
        ? '$mensaje (generado en la app con los datos en pantalla)'
        : mensaje;
  }
}
