import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/reportes_repository.dart';
import '../domain/reporte.dart';

/// Tablas que se pueden consultar (`GET /reportes`).
class CatalogoReportesNotifier extends AsyncNotifier<List<TablaReporte>> {
  @override
  Future<List<TablaReporte>> build() =>
      ref.watch(reportesRepositoryProvider).catalogo();
}

final catalogoReportesProvider =
    AsyncNotifierProvider.autoDispose<
      CatalogoReportesNotifier,
      List<TablaReporte>
    >(CatalogoReportesNotifier.new);

/// Consulta elegida. Empieza en la primera tabla con el mes en curso; es
/// `null` mientras no hay catálogo.
class ConsultaReporteNotifier extends Notifier<ConsultaReporte?> {
  @override
  ConsultaReporte? build() {
    final tablas = ref.watch(catalogoReportesProvider).value;
    if (tablas == null || tablas.isEmpty) {
      return null;
    }
    final hoy = DateTime.now();
    return ConsultaReporte(
      tabla: tablas.first,
      desde: DateTime(hoy.year, hoy.month),
      hasta: DateTime(hoy.year, hoy.month, hoy.day),
    );
  }

  void _cambiar(ConsultaReporte Function(ConsultaReporte actual) cambio) {
    final actual = state;
    if (actual != null) {
      state = cambio(actual);
    }
  }

  void elegirTabla(TablaReporte tabla) => _cambiar((c) => c.conTabla(tabla));

  void elegirPeriodo(DateTime desde, DateTime hasta) =>
      _cambiar((c) => c.conPeriodo(desde, hasta));

  void filtrar(String clave, String? valor) =>
      _cambiar((c) => c.conFiltro(clave, valor));

  void limpiarFiltros() => _cambiar((c) => c.sinFiltros());

  void ordenarPor(String columna) => _cambiar((c) => c.ordenarPor(columna));
}

final consultaReporteProvider =
    NotifierProvider.autoDispose<ConsultaReporteNotifier, ConsultaReporte?>(
      ConsultaReporteNotifier.new,
    );

/// Vista previa de la consulta elegida. Al cambiar un filtro o el orden
/// conserva la anterior mientras carga la nueva.
class VistaPreviaReporteNotifier extends AsyncNotifier<VistaPreviaReporte?> {
  @override
  Future<VistaPreviaReporte?> build() async {
    final consulta = ref.watch(consultaReporteProvider);
    if (consulta == null) {
      return null;
    }
    return ref.watch(reportesRepositoryProvider).vistaPrevia(consulta);
  }
}

final vistaPreviaReporteProvider =
    AsyncNotifierProvider.autoDispose<
      VistaPreviaReporteNotifier,
      VistaPreviaReporte?
    >(VistaPreviaReporteNotifier.new);
