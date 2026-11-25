import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../../puntos/domain/sector.dart';

/// Qué puntos de reciclaje dibuja el mapa de flota: los sectores con
/// recolección hoy, un sector, los puntos sin sector o todos.
sealed class FiltroSectorMapa {
  const FiltroSectorMapa();

  /// Valor guardado en SharedPreferences.
  String get clave;

  static FiltroSectorMapa desdeClave(String? clave) {
    switch (clave) {
      case 'todos':
        return const FiltroTodos();
      case 'sin_sector':
        return const FiltroSinSector();
      case 'hoy':
      case null:
        return const FiltroHoy();
    }
    if (clave.startsWith('sector:')) {
      final id = int.tryParse(clave.substring('sector:'.length));
      if (id != null) {
        return FiltroUnSector(id);
      }
    }
    return const FiltroHoy();
  }
}

/// Sectores cuyo calendario incluye el día de negocio actual.
class FiltroHoy extends FiltroSectorMapa {
  const FiltroHoy();

  @override
  String get clave => 'hoy';
}

class FiltroTodos extends FiltroSectorMapa {
  const FiltroTodos();

  @override
  String get clave => 'todos';
}

/// Puntos que aún no tienen sector asignado (por revisar).
class FiltroSinSector extends FiltroSectorMapa {
  const FiltroSinSector();

  @override
  String get clave => 'sin_sector';
}

class FiltroUnSector extends FiltroSectorMapa {
  const FiltroUnSector(this.sectorId);

  final int sectorId;

  @override
  String get clave => 'sector:$sectorId';

  @override
  bool operator ==(Object other) =>
      other is FiltroUnSector && other.sectorId == sectorId;

  @override
  int get hashCode => sectorId.hashCode;
}

const List<String> _nombresDias = <String>[
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// Nombre del día ISO (1 = lunes … 7 = domingo).
String nombreDiaIso(int diaIso) => _nombresDias[(diaIso - 1) % 7];

/// Sectores con recolección el [diaIso] (1 = lunes … 7 = domingo).
List<Sector> sectoresDelDia(List<Sector> sectores, int diaIso) => <Sector>[
  for (final Sector s in sectores)
    if (s.diasRecoleccion.contains(diaIso)) s,
];

/// Puntos que corresponden al [filtro]. [diaIso] es el día de negocio actual.
List<PuntoReciclaje> filtrarPuntosPorSector(
  List<PuntoReciclaje> puntos,
  FiltroSectorMapa filtro, {
  required List<Sector> sectores,
  required int diaIso,
}) {
  switch (filtro) {
    case FiltroTodos():
      return puntos;
    case FiltroSinSector():
      return <PuntoReciclaje>[
        for (final PuntoReciclaje p in puntos)
          if (p.sectorId == null) p,
      ];
    case FiltroUnSector(:final int sectorId):
      return <PuntoReciclaje>[
        for (final PuntoReciclaje p in puntos)
          if (p.sectorId == sectorId) p,
      ];
    case FiltroHoy():
      final ids = <int>{
        for (final Sector s in sectoresDelDia(sectores, diaIso)) s.id,
      };
      return <PuntoReciclaje>[
        for (final PuntoReciclaje p in puntos)
          if (p.sectorId != null && ids.contains(p.sectorId)) p,
      ];
  }
}

/// Clave en SharedPreferences (preferencia de cada usuario en su equipo).
const String filtroSectorMapaKey = 'mapa_filtro_sector';

final filtroSectorMapaProvider =
    NotifierProvider<FiltroSectorMapaNotifier, FiltroSectorMapa>(
      FiltroSectorMapaNotifier.new,
    );

class FiltroSectorMapaNotifier extends Notifier<FiltroSectorMapa> {
  @override
  FiltroSectorMapa build() => FiltroSectorMapa.desdeClave(
    ref.watch(sharedPreferencesProvider).getString(filtroSectorMapaKey),
  );

  void elegir(FiltroSectorMapa filtro) {
    state = filtro;
    unawaited(
      ref
          .read(sharedPreferencesProvider)
          .setString(filtroSectorMapaKey, filtro.clave),
    );
  }
}
