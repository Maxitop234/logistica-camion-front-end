import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../rutas/domain/ruta_activa.dart';
import '../domain/flota_en_vivo.dart';

/// Intervalo de polling del mapa de flota (10–15 s según el SLA de 30 s).
const Duration intervaloPollingFlota = Duration(seconds: 12);

final fleetMapPollingProvider =
    NotifierProvider.autoDispose<FleetMapPollingNotifier, FlotaEnVivo>(
      FleetMapPollingNotifier.new,
    );

/// Polling del mapa de flota **simulado** (solo representación visual).
///
/// Cada [intervaloPollingFlota] avanza los camiones por recorridos fijos de
/// Temuco y Padre Las Casas y sube levemente el llenado de los contenedores,
/// como lo harían el GPS de los teléfonos y los sensores ESP32. Cuando existan
/// `GET /api/v1/gps/flota` y la telemetría IoT, este notifier los consultará
/// con el mismo intervalo. El timer se cancela al salir de la vista.
class FleetMapPollingNotifier extends Notifier<FlotaEnVivo> {
  Timer? _timer;
  int _tick = 0;

  @override
  FlotaEnVivo build() {
    _tick = 0;
    _timer = Timer.periodic(intervaloPollingFlota, (_) => actualizar());
    ref.onDispose(() => _timer?.cancel());
    return _foto();
  }

  /// Hace una "consulta" inmediata (botón Actualizar).
  void actualizar() {
    _tick++;
    state = _foto();
  }

  FlotaEnVivo _foto() {
    final ahora = DateTime.now();
    return FlotaEnVivo(
      camiones: <CamionEnMapa>[
        for (final _CamionSimulado c in _camiones) c.en(_tick, ahora),
      ],
      contenedores: <ContenedorIot>[
        for (final _ContenedorSimulado c in _contenedores) c.en(_tick, ahora),
      ],
      actualizadoEn: ahora,
      consultas: _tick + 1,
    );
  }
}

class _CamionSimulado {
  const _CamionSimulado({
    required this.id,
    required this.patente,
    required this.chofer,
    required this.recorrido,
    required this.paradasTotales,
    this.enRuta = true,
  });

  final int id;
  final String patente;
  final String chofer;
  final List<GeoPunto> recorrido;
  final int paradasTotales;
  final bool enRuta;

  CamionEnMapa en(int tick, DateTime ahora) {
    if (!enRuta) {
      return CamionEnMapa(
        id: id,
        patente: patente,
        chofer: chofer,
        posicion: recorrido.first,
        velocidadKmh: 0,
        enRuta: false,
        paradasAtendidas: 0,
        paradasTotales: 0,
        ultimaActualizacion: ahora.subtract(const Duration(minutes: 42)),
      );
    }
    // Cuatro consultas por tramo del recorrido; al final vuelve a empezar.
    const pasosPorTramo = 4;
    final tramos = recorrido.length - 1;
    final paso = (tick + id * 3) % (tramos * pasosPorTramo);
    final tramo = paso ~/ pasosPorTramo;
    final t = (paso % pasosPorTramo) / pasosPorTramo;
    final a = recorrido[tramo];
    final b = recorrido[tramo + 1];
    return CamionEnMapa(
      id: id,
      patente: patente,
      chofer: chofer,
      posicion: GeoPunto(
        a.latitud + (b.latitud - a.latitud) * t,
        a.longitud + (b.longitud - a.longitud) * t,
      ),
      velocidadKmh: t == 0 ? 8 : 24.0 + (paso % 3) * 7,
      enRuta: true,
      paradasAtendidas: (tramo * paradasTotales / tramos).floor(),
      paradasTotales: paradasTotales,
      ultimaActualizacion: ahora.subtract(Duration(seconds: 3 + id * 2)),
    );
  }
}

class _ContenedorSimulado {
  const _ContenedorSimulado({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.posicion,
    required this.porcentajeInicial,
    required this.tipoSensor,
    required this.bateria,
    this.falla = false,
  });

  final int id;
  final String nombre;
  final String direccion;
  final GeoPunto posicion;
  final int porcentajeInicial;
  final String tipoSensor;
  final double bateria;
  final bool falla;

  ContenedorIot en(int tick, DateTime ahora) {
    // Sube 1 % cada dos consultas (sin pasar de 100); el sensor con falla no
    // reporta.
    final porcentaje = falla
        ? porcentajeInicial
        : (porcentajeInicial + tick ~/ 2).clamp(0, 100);
    return ContenedorIot(
      id: id,
      nombre: nombre,
      direccion: direccion,
      posicion: posicion,
      porcentaje: porcentaje,
      tipoSensor: tipoSensor,
      bateriaVoltaje: bateria,
      ultimoHeartbeat: falla
          ? ahora.subtract(const Duration(hours: 5, minutes: 12))
          : ahora.subtract(Duration(minutes: 1 + id % 9)),
      falla: falla,
    );
  }
}

const GeoPunto _planta = GeoPunto(-38.7655, -72.5865);

const List<_CamionSimulado> _camiones = <_CamionSimulado>[
  _CamionSimulado(
    id: 1,
    patente: 'KJTR-21',
    chofer: 'Pedro Soto',
    paradasTotales: 6,
    recorrido: <GeoPunto>[
      _planta,
      GeoPunto(-38.7495, -72.5900),
      GeoPunto(-38.7400, -72.5850),
      GeoPunto(-38.7359, -72.5904),
      GeoPunto(-38.7330, -72.6100),
      GeoPunto(-38.7180, -72.6050),
    ],
  ),
  _CamionSimulado(
    id: 2,
    patente: 'LBPF-48',
    chofer: 'Ana Huenchullán',
    paradasTotales: 5,
    recorrido: <GeoPunto>[
      _planta,
      GeoPunto(-38.7700, -72.5950),
      GeoPunto(-38.7560, -72.6100),
      GeoPunto(-38.7480, -72.6170),
      GeoPunto(-38.7400, -72.6300),
    ],
  ),
  _CamionSimulado(
    id: 3,
    patente: 'HZRT-07',
    chofer: 'Luis Painemal',
    paradasTotales: 4,
    recorrido: <GeoPunto>[
      _planta,
      GeoPunto(-38.7480, -72.5700),
      GeoPunto(-38.7300, -72.5720),
      GeoPunto(-38.7230, -72.5800),
    ],
  ),
  _CamionSimulado(
    id: 4,
    patente: 'GGTS-90',
    chofer: 'Sin chofer',
    paradasTotales: 0,
    enRuta: false,
    recorrido: <GeoPunto>[_planta],
  ),
];

const List<_ContenedorSimulado> _contenedores = <_ContenedorSimulado>[
  _ContenedorSimulado(
    id: 1,
    nombre: 'Condominio Los Pablos',
    direccion: 'Av. Pablo Neruda 01450',
    posicion: GeoPunto(-38.7180, -72.6050),
    porcentajeInicial: 93,
    tipoSensor: 'Ultrasónico HC-SR04',
    bateria: 3.92,
  ),
  _ContenedorSimulado(
    id: 2,
    nombre: 'Punto limpio Av. Alemania',
    direccion: 'Av. Alemania 0671',
    posicion: GeoPunto(-38.7330, -72.6100),
    porcentajeInicial: 78,
    tipoSensor: 'Híbrido',
    bateria: 3.71,
  ),
  _ContenedorSimulado(
    id: 3,
    nombre: 'Feria Pinto',
    direccion: 'Av. Barros Arana 1150',
    posicion: GeoPunto(-38.7400, -72.5850),
    porcentajeInicial: 55,
    tipoSensor: 'Peso HX711',
    bateria: 3.55,
  ),
  _ContenedorSimulado(
    id: 4,
    nombre: 'Plaza Aníbal Pinto',
    direccion: 'Calle Bulnes con Claro Solar',
    posicion: GeoPunto(-38.7359, -72.5904),
    porcentajeInicial: 24,
    tipoSensor: 'Ultrasónico HC-SR04',
    bateria: 4.05,
  ),
  _ContenedorSimulado(
    id: 5,
    nombre: 'Universidad de La Frontera',
    direccion: 'Av. Francisco Salazar 01145',
    posicion: GeoPunto(-38.7480, -72.6170),
    porcentajeInicial: 88,
    tipoSensor: 'Ultrasónico HC-SR04',
    bateria: 3.80,
  ),
  _ContenedorSimulado(
    id: 6,
    nombre: 'Municipalidad de Padre Las Casas',
    direccion: 'Calle Maquehue 1441',
    posicion: GeoPunto(-38.7700, -72.5950),
    porcentajeInicial: 6,
    tipoSensor: 'Híbrido',
    bateria: 3.98,
  ),
  _ContenedorSimulado(
    id: 7,
    nombre: 'Pueblo Nuevo',
    direccion: 'Av. Javiera Carrera 1300',
    posicion: GeoPunto(-38.7230, -72.5800),
    porcentajeInicial: 67,
    tipoSensor: 'Ultrasónico HC-SR04',
    bateria: 3.22,
    falla: true,
  ),
];
