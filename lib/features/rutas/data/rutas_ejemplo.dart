import '../domain/estado_llenado.dart';
import '../domain/planta.dart';
import '../domain/ruta_activa.dart';

/// Datos de ejemplo del generador de rutas. Se usan solo mientras el backend
/// responde 404 en `/rutas` (endpoint aún no implementado); la interfaz lo
/// indica con un aviso.

class _PuntoEjemplo {
  const _PuntoEjemplo(
    this.id,
    this.nombre,
    this.direccion,
    this.ubicacion,
    this.estado,
  );

  final int id;
  final String nombre;
  final String direccion;
  final GeoPunto ubicacion;
  final EstadoLlenado estado;
}

const List<_PuntoEjemplo> _puntos = <_PuntoEjemplo>[
  _PuntoEjemplo(
    1,
    'Condominio Los Pablos',
    'Av. Pablo Neruda 01450',
    GeoPunto(-38.7180, -72.6050),
    EstadoLlenado.lleno,
  ),
  _PuntoEjemplo(
    2,
    'Punto limpio Av. Alemania',
    'Av. Alemania 0671',
    GeoPunto(-38.7330, -72.6100),
    EstadoLlenado.alto,
  ),
  _PuntoEjemplo(
    3,
    'Feria Pinto',
    'Av. Barros Arana 1150',
    GeoPunto(-38.7400, -72.5850),
    EstadoLlenado.medio,
  ),
  _PuntoEjemplo(
    4,
    'Plaza Aníbal Pinto',
    'Calle Bulnes con Claro Solar',
    GeoPunto(-38.7359, -72.5904),
    EstadoLlenado.bajo,
  ),
  _PuntoEjemplo(
    5,
    'Universidad de La Frontera',
    'Av. Francisco Salazar 01145',
    GeoPunto(-38.7480, -72.6170),
    EstadoLlenado.alto,
  ),
  _PuntoEjemplo(
    6,
    'Municipalidad de Padre Las Casas',
    'Calle Maquehue 1441',
    GeoPunto(-38.7700, -72.5950),
    EstadoLlenado.vacio,
  ),
  _PuntoEjemplo(
    7,
    'Pueblo Nuevo',
    'Av. Javiera Carrera 1300',
    GeoPunto(-38.7230, -72.5800),
    EstadoLlenado.lleno,
  ),
  _PuntoEjemplo(
    8,
    'Estadio Germán Becker',
    'Av. Pablo Neruda 1200',
    GeoPunto(-38.7450, -72.6230),
    EstadoLlenado.medio,
  ),
  _PuntoEjemplo(
    9,
    'Mall Portal Temuco',
    'Av. Alemania 0945',
    GeoPunto(-38.7315, -72.6185),
    EstadoLlenado.lleno,
  ),
  _PuntoEjemplo(
    10,
    'Costanera del Cautín',
    'Av. Costanera 2100',
    GeoPunto(-38.7560, -72.5800),
    EstadoLlenado.bajo,
  ),
  _PuntoEjemplo(
    11,
    'Villa Las Araucarias',
    'Pasaje Los Copihues 340',
    GeoPunto(-38.7615, -72.6040),
    EstadoLlenado.medio,
  ),
  _PuntoEjemplo(
    12,
    'Hospital Hernán Henríquez',
    'Calle Manuel Montt 115',
    GeoPunto(-38.7395, -72.6000),
    EstadoLlenado.bajo,
  ),
];

/// Almacén en memoria de las rutas de ejemplo (sobrevive mientras la app
/// está abierta, para que una ruta "generada" aparezca en el listado).
class RutasEjemplo {
  RutasEjemplo() {
    final hoy = DateTime.now();
    _rutas
      ..add(
        _construir(
          id: 101,
          fecha: hoy,
          camion: (1, 'AA1111'),
          chofer: (1, 'Pedro Ejemplo Soto'),
          estado: EstadoRuta.enCurso,
          recolectadas: 2,
        ),
      )
      ..add(
        _construir(
          id: 102,
          fecha: hoy,
          camion: (2, 'BB2222'),
          chofer: (2, 'Camila Ejemplo Rojas'),
          estado: EstadoRuta.planificada,
          puntosIds: const <int>{2, 5, 9},
        ),
      );
  }

  final List<RutaActiva> _rutas = <RutaActiva>[];
  int _siguienteId = 103;

  List<RutaActiva> listar(DateTime fecha, EstadoRuta? estado) {
    final dia = fechaApi(fecha);
    return <RutaActiva>[
      for (final RutaActiva r in _rutas)
        if (r.fechaProgramada == dia && (estado == null || r.estado == estado))
          r,
    ]..sort((RutaActiva a, RutaActiva b) => b.id.compareTo(a.id));
  }

  RutaActiva generar({
    required DateTime fecha,
    required (int, String) camion,
    required (int, String) chofer,
  }) {
    final ruta = _construir(
      id: _siguienteId++,
      fecha: fecha,
      camion: camion,
      chofer: chofer,
      estado: EstadoRuta.planificada,
    );
    _rutas.add(ruta);
    return ruta;
  }

  /// Arma una ruta como lo haría el backend: separa los puntos listos (alto y
  /// lleno), los ordena por vecino más cercano desde la planta y estima
  /// distancia y horas de llegada (25 km/h, 6 min por parada, inicio 08:00).
  RutaActiva _construir({
    required int id,
    required DateTime fecha,
    required (int, String) camion,
    required (int, String) chofer,
    required EstadoRuta estado,
    int recolectadas = 0,
    Set<int>? puntosIds,
  }) {
    final listos = <_PuntoEjemplo>[
      for (final _PuntoEjemplo p in _puntos)
        if (p.estado.listoParaRecolectar &&
            (puntosIds == null || puntosIds.contains(p.id)))
          p,
    ];
    final orden = <_PuntoEjemplo>[];
    var actual = plantaTerranova;
    var km = 0.0;
    var hora = DateTime(fecha.year, fecha.month, fecha.day, 8);
    final llegadas = <DateTime>[];
    while (listos.isNotEmpty) {
      listos.sort(
        (_PuntoEjemplo a, _PuntoEjemplo b) => distanciaKm(
          actual,
          a.ubicacion,
        ).compareTo(distanciaKm(actual, b.ubicacion)),
      );
      final p = listos.removeAt(0);
      final tramo = distanciaKm(actual, p.ubicacion) * 1.3;
      km += tramo;
      hora = hora.add(Duration(minutes: (tramo / 25 * 60).round()));
      llegadas.add(hora);
      hora = hora.add(const Duration(minutes: 6));
      orden.add(p);
      actual = p.ubicacion;
    }
    km += distanciaKm(actual, plantaTerranova) * 1.3;
    final duracion = hora
        .difference(DateTime(fecha.year, fecha.month, fecha.day, 8))
        .inMinutes;

    return RutaActiva(
      id: id,
      fechaProgramada: fechaApi(fecha),
      estado: estado,
      camionId: camion.$1,
      camionPatente: camion.$2,
      choferId: chofer.$1,
      choferNombre: chofer.$2,
      distanciaKm: double.parse(km.toStringAsFixed(1)),
      duracionMin: duracion,
      totalPuntosEvaluados: _puntos.length,
      puntosIncluidos: orden.length,
      puntosExcluidos: _puntos.length - orden.length,
      paradas: <Parada>[
        for (var i = 0; i < orden.length; i++)
          Parada(
            id: id * 100 + i + 1,
            puntoId: orden[i].id,
            orden: i + 1,
            nombre: orden[i].nombre,
            direccion: orden[i].direccion,
            ubicacion: orden[i].ubicacion,
            estadoLlenadoInicial: orden[i].estado,
            estado: i < recolectadas
                ? EstadoParada.recolectado
                : EstadoParada.pendiente,
            horaEstimada: llegadas[i],
            horaReal: i < recolectadas
                ? llegadas[i].add(Duration(minutes: 3 + i * 2))
                : null,
          ),
      ],
    );
  }
}
