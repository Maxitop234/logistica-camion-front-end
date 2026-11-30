import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../camiones/application/camiones_notifier.dart';
import '../../choferes/application/choferes_notifier.dart';
import '../data/rutas_repository.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import '../domain/trayecto.dart';
import 'reparto_notifier.dart';
import '../../../core/format/zona_horaria.dart';

/// Filtros del listado de rutas y fecha usada al generar. La fecha no
/// filtra el listado: el administrador ve siempre todas las rutas.
class FiltroRutas {
  const FiltroRutas({
    required this.fecha,
    this.estado,
    this.limiteCerradas = limiteCerradasInicial,
  });

  /// Rutas completadas o canceladas que se muestran antes de "Ver más".
  static const int limiteCerradasInicial = 10;

  final DateTime fecha;
  final EstadoRuta? estado;
  final int limiteCerradas;
}

final filtroRutasProvider = NotifierProvider<FiltroRutasNotifier, FiltroRutas>(
  FiltroRutasNotifier.new,
);

class FiltroRutasNotifier extends Notifier<FiltroRutas> {
  @override
  FiltroRutas build() {
    return FiltroRutas(fecha: hoyNegocio());
  }

  void fecha(DateTime fecha) => state = FiltroRutas(
    fecha: fecha,
    estado: state.estado,
    limiteCerradas: state.limiteCerradas,
  );

  void estado(EstadoRuta? estado) =>
      state = FiltroRutas(fecha: state.fecha, estado: estado);

  /// Muestra más rutas completadas o canceladas.
  void verMas() => state = FiltroRutas(
    fecha: state.fecha,
    estado: state.estado,
    limiteCerradas: state.limiteCerradas + FiltroRutas.limiteCerradasInicial,
  );
}

/// Rutas activas (en curso y planificadas, todas) y las cerradas más
/// recientes (completadas y canceladas, hasta el límite del filtro).
class ListadoRutasDatos {
  const ListadoRutasDatos({
    required this.activas,
    required this.cerradas,
    required this.hayMasCerradas,
    this.esEjemplo = false,
  });

  final List<RutaActiva> activas;
  final List<RutaActiva> cerradas;
  final bool hayMasCerradas;
  final bool esEjemplo;

  bool get vacio => activas.isEmpty && cerradas.isEmpty;
}

const List<EstadoRuta> _estadosActivos = <EstadoRuta>[
  EstadoRuta.enCurso,
  EstadoRuta.pendienteUbicacion,
  EstadoRuta.planificada,
];
const List<EstadoRuta> _estadosCerrados = <EstadoRuta>[
  EstadoRuta.completada,
  EstadoRuta.cancelada,
];

final rutasProvider =
    AsyncNotifierProvider.autoDispose<RutasNotifier, ListadoRutasDatos>(
      RutasNotifier.new,
    );

/// Listado de rutas del administrador y generación de rutas nuevas.
class RutasNotifier extends AsyncNotifier<ListadoRutasDatos> {
  @override
  Future<ListadoRutasDatos> build() async {
    final (EstadoRuta? estado, int limite) = ref.watch(
      filtroRutasProvider.select(
        (FiltroRutas f) => (f.estado, f.limiteCerradas),
      ),
    );
    final repo = ref.watch(rutasRepositoryProvider);
    final activos = <EstadoRuta>[
      for (final EstadoRuta e in _estadosActivos)
        if (estado == null || estado == e) e,
    ];
    final cerrados = <EstadoRuta>[
      for (final EstadoRuta e in _estadosCerrados)
        if (estado == null || estado == e) e,
    ];
    final activas = activos.isEmpty
        ? null
        : await repo.listar(estados: activos);
    // Se pide una de más para saber si hay que ofrecer "Ver más".
    final cerradas = cerrados.isEmpty
        ? null
        : await repo.listar(estados: cerrados, limite: limite + 1);
    final listaActivas = activas?.datos ?? const <RutaActiva>[];
    final listaCerradas = <RutaActiva>[
      for (final RutaActiva r in cerradas?.datos ?? const <RutaActiva>[])
        if (cerrados.contains(r.estado)) r,
    ];
    return ListadoRutasDatos(
      // Primero las en curso y luego las planificadas.
      activas: <RutaActiva>[
        for (final EstadoRuta e in activos)
          ...listaActivas.where((RutaActiva r) => r.estado == e),
      ],
      cerradas: listaCerradas.take(limite).toList(),
      hayMasCerradas: listaCerradas.length > limite,
      esEjemplo:
          (activas?.esEjemplo ?? false) || (cerradas?.esEjemplo ?? false),
    );
  }

  /// Cancela la ruta con su motivo y recarga el listado.
  Future<void> cancelar(int rutaId, String motivo) async {
    await ref.read(rutasRepositoryProvider).cancelar(rutaId, motivo);
    _recargar();
  }

  /// Calcula una ruta pendiente desde un punto elegido en el mapa.
  Future<void> elegirOrigen(int rutaId, GeoPunto origen) async {
    await ref.read(rutasRepositoryProvider).elegirOrigen(rutaId, origen);
    _recargar();
  }

  /// Genera la ruta y recarga el listado. Lanza `ApiException` si el backend
  /// la rechaza (p. ej. no hay puntos listos o el camión no está disponible).
  Future<ConOrigen<RutaActiva>> generar({
    required int camionId,
    required String camionPatente,
    required int choferId,
    required String choferNombre,
    Trayecto trayecto = const Trayecto(),
    int? cantidad,
    Criterio? criterio,
    bool manual = false,
    List<int>? puntoIds,
  }) async {
    final ruta = await ref
        .read(rutasRepositoryProvider)
        .generar(
          camionId: camionId,
          camionPatente: camionPatente,
          choferId: choferId,
          choferNombre: choferNombre,
          fecha: ref.read(filtroRutasProvider).fecha,
          trayecto: trayecto,
          cantidad: cantidad,
          criterio: criterio,
          manual: manual,
          puntoIds: puntoIds,
        );
    _recargar();
    return ruta;
  }

  /// Recarga el listado y los choferes y camiones, cuya ruta activa cambió.
  void _recargar() {
    ref
      ..invalidateSelf()
      ..invalidate(choferesProvider)
      ..invalidate(camionesProvider)
      ..invalidate(puntosParaRepartirProvider);
  }
}
