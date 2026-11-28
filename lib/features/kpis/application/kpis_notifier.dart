import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/export/guardar_archivo.dart';
import '../../rutas/data/rutas_repository.dart';
import '../data/kpis_repository.dart';
import '../domain/kpi_dashboard.dart';
import 'alertas_notifier.dart';
import '../../../core/format/zona_horaria.dart';

final filtroKpiProvider = NotifierProvider<FiltroKpiNotifier, FiltroKpi>(
  FiltroKpiNotifier.new,
);

/// Por defecto: últimos 30 días agrupados por semana.
class FiltroKpiNotifier extends Notifier<FiltroKpi> {
  @override
  FiltroKpi build() {
    final fin = hoyNegocio();
    return FiltroKpi(
      fechaInicio: fin.subtract(const Duration(days: 29)),
      fechaFin: fin,
      agrupacion: Agrupacion.semana,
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

  /// Actualiza los parámetros operativos en el backend y recalcula KPI y alertas.
  Future<void> guardarParametros(Map<String, double> valores) async {
    await ref.read(kpisRepositoryProvider).guardarParametros(valores);
    ref.invalidate(alertasProvider);
    ref.invalidateSelf();
    await future;
  }

  /// Exporta el reporte desde el backend y lo guarda en el dispositivo.
  Future<String> exportar(SeleccionExportacion seleccion) async {
    final reporte = await ref
        .read(kpisRepositoryProvider)
        .exportar(ref.read(filtroKpiProvider), seleccion);
    return ref.read(guardarArchivoProvider)(
      reporte.nombre,
      reporte.bytes,
      reporte.tipo,
    );
  }
}
