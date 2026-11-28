/// Acciones que se aplican a varios puntos a la vez
/// (`POST /api/v1/puntos/masivo`). Editar sigue siendo uno por uno.
enum AccionMasiva {
  desactivar(
    'desactivar',
    'Desactivar',
    ('Se desactivará', 'Se desactivarán'),
    ('Se desactivó', 'Se desactivaron'),
  ),
  reactivar(
    'reactivar',
    'Reactivar',
    ('Se reactivará', 'Se reactivarán'),
    ('Se reactivó', 'Se reactivaron'),
  ),
  eliminar(
    'eliminar',
    'Eliminar',
    ('Se eliminará', 'Se eliminarán'),
    ('Se eliminó', 'Se eliminaron'),
  ),
  cambiarSector(
    'cambiar_sector',
    'Cambiar sector',
    ('Cambiará de sector', 'Cambiarán de sector'),
    ('Cambió de sector', 'Cambiaron de sector'),
  ),
  cambiarTipo(
    'cambiar_tipo',
    'Cambiar tipo',
    ('Cambiará de tipo', 'Cambiarán de tipo'),
    ('Cambió de tipo', 'Cambiaron de tipo'),
  );

  const AccionMasiva(this.api, this.etiqueta, this.futuro, this.pasado);

  final String api;
  final String etiqueta;

  /// Verbo en singular y plural, antes y después de aplicar.
  final (String, String) futuro;
  final (String, String) pasado;
}

enum MotivoOmision { enRuta, conHistorial, sinCambios }

/// Punto que la acción no puede o no necesita tocar.
class PuntoOmitido {
  const PuntoOmitido({
    required this.id,
    required this.nombre,
    required this.activo,
    required this.codigo,
    required this.motivo,
  });

  factory PuntoOmitido.fromJson(Map<String, dynamic> json) => PuntoOmitido(
    id: json['id'] as int,
    nombre: (json['nombre'] as String?) ?? '',
    activo: (json['activo'] as bool?) ?? true,
    codigo: switch (json['codigo']) {
      'en_ruta' => MotivoOmision.enRuta,
      'con_historial' => MotivoOmision.conHistorial,
      _ => MotivoOmision.sinCambios,
    },
    motivo: (json['motivo'] as String?) ?? '',
  );

  final int id;
  final String nombre;
  final bool activo;
  final MotivoOmision codigo;
  final String motivo;
}

/// Lo que pasó (o pasaría, si fue una simulación) con la selección.
class ResultadoMasivo {
  const ResultadoMasivo({
    this.aplicados = const <int>[],
    this.desactivados = const <int>[],
    this.omitidos = const <PuntoOmitido>[],
  });

  factory ResultadoMasivo.fromJson(Map<String, dynamic> json) {
    List<int> ids(Object? valor) =>
        valor is List ? valor.whereType<int>().toList() : const <int>[];
    final omitidos = json['omitidos'];

    return ResultadoMasivo(
      aplicados: ids(json['aplicados']),
      desactivados: ids(json['desactivados']),
      omitidos: omitidos is List
          ? omitidos
                .whereType<Map<String, dynamic>>()
                .map(PuntoOmitido.fromJson)
                .toList()
          : const <PuntoOmitido>[],
    );
  }

  final List<int> aplicados;

  /// Al eliminar: los que tenían historial y se desactivaron.
  final List<int> desactivados;
  final List<PuntoOmitido> omitidos;

  int cuantos(MotivoOmision codigo) =>
      omitidos.where((PuntoOmitido o) => o.codigo == codigo).length;

  /// Puntos con historial que todavía se pueden desactivar.
  int get desactivables => omitidos
      .where(
        (PuntoOmitido o) => o.codigo == MotivoOmision.conHistorial && o.activo,
      )
      .length;
}

String _puntos(int n) => n == 1 ? '1 punto' : '$n puntos';

String _verboDesactivar(int n, bool realizado) {
  final (String uno, String varios) = realizado
      ? AccionMasiva.desactivar.pasado
      : AccionMasiva.desactivar.futuro;
  return n == 1 ? uno : varios;
}

/// Frases del resumen, p. ej. «Se desactivarán 12 puntos.» y «3 se omiten
/// porque están en ruta.».
List<String> resumenMasivo(
  AccionMasiva accion,
  ResultadoMasivo r, {
  bool realizado = false,
}) {
  final (String uno, String varios) = realizado ? accion.pasado : accion.futuro;
  final verbo = r.aplicados.length == 1 ? uno : varios;
  final enRuta = r.cuantos(MotivoOmision.enRuta);
  final conHistorial = r.cuantos(MotivoOmision.conHistorial);
  final sinCambios = r.cuantos(MotivoOmision.sinCambios);
  final omiten = realizado ? 'se omitió' : 'se omite';
  final omitenVarios = realizado ? 'se omitieron' : 'se omiten';

  return <String>[
    '$verbo ${_puntos(r.aplicados.length)}.',
    if (r.desactivados.isNotEmpty)
      '${_verboDesactivar(r.desactivados.length, realizado)} '
          '${_puntos(r.desactivados.length)} con historial.',
    if (enRuta > 0)
      '$enRuta ${enRuta == 1 ? '$omiten porque está' : '$omitenVarios porque están'} en ruta.',
    if (conHistorial > 0)
      '$conHistorial no se ${conHistorial == 1 ? 'puede eliminar porque tiene' : 'pueden eliminar porque tienen'} historial.',
    if (sinCambios > 0)
      '$sinCambios no ${sinCambios == 1 ? 'necesita' : 'necesitan'} cambios.',
  ];
}
