import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/flota/application/filtro_sector_mapa_notifier.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/punto_reciclaje.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/sector.dart';

PuntoReciclaje _punto(int id, int? sectorId) =>
    PuntoReciclaje.fromJson(<String, dynamic>{
      'id': id,
      'nombre': 'Punto $id',
      'direccion': 'Calle $id',
      'tipo_punto': 'calle',
      'latitud': -38.73,
      'longitud': -72.6,
      'porcentaje_llenado': 50,
      'estado_llenado': 'medio',
      'altura_contenedor_cm': 120.0,
      'activo': true,
      'sector_id': sectorId,
    });

void main() {
  const sectores = <Sector>[
    Sector(id: 1, nombre: 'Poniente', diasRecoleccion: <int>[1, 3, 5]),
    Sector(id: 2, nombre: 'Labranza', diasRecoleccion: <int>[4]),
  ];
  final puntos = <PuntoReciclaje>[
    _punto(1, 1),
    _punto(2, 1),
    _punto(3, 2),
    _punto(4, null),
  ];

  List<int> ids(FiltroSectorMapa filtro, {int dia = 1}) => <int>[
    for (final PuntoReciclaje p in filtrarPuntosPorSector(
      puntos,
      filtro,
      sectores: sectores,
      diaIso: dia,
    ))
      p.id,
  ];

  test('hoy incluye solo los sectores con recolección ese día', () {
    expect(ids(const FiltroHoy()), <int>[1, 2]);
    expect(ids(const FiltroHoy(), dia: 4), <int>[3]);
    expect(ids(const FiltroHoy(), dia: 7), isEmpty);
  });

  test('un sector, sin sector y todos', () {
    expect(ids(const FiltroUnSector(2)), <int>[3]);
    expect(ids(const FiltroSinSector()), <int>[4]);
    expect(ids(const FiltroTodos()), <int>[1, 2, 3, 4]);
  });

  test('la clave guardada se interpreta y una inválida vuelve a hoy', () {
    for (final FiltroSectorMapa f in <FiltroSectorMapa>[
      const FiltroHoy(),
      const FiltroTodos(),
      const FiltroSinSector(),
      const FiltroUnSector(7),
    ]) {
      expect(FiltroSectorMapa.desdeClave(f.clave), f);
    }
    expect(FiltroSectorMapa.desdeClave(null), const FiltroHoy());
    expect(FiltroSectorMapa.desdeClave('sector:x'), const FiltroHoy());
    expect(FiltroSectorMapa.desdeClave('otro'), const FiltroHoy());
    expect(nombreDiaIso(3), 'miércoles');
  });
}
