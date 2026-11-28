import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/flota/application/filtro_en_ruta_notifier.dart';
import 'package:logistica_camion_front_end/features/flota/presentation/filtro_en_ruta_chips.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/punto_reciclaje.dart';

PuntoReciclaje _punto(int id, {int? chofer}) =>
    PuntoReciclaje.fromJson(<String, dynamic>{
      'id': id,
      'latitud': -38.7,
      'longitud': -72.6,
      'en_ruta': chofer == null
          ? null
          : <String, dynamic>{
              'ruta_id': 10 + chofer,
              'estado': 'planificada',
              'chofer_id': chofer,
              'chofer': 'Chofer $chofer',
              'patente': 'AA1111',
            },
    });

void main() {
  final puntos = <PuntoReciclaje>[
    _punto(1),
    _punto(2, chofer: 7),
    _punto(3, chofer: 3),
  ];

  List<int> ids(FiltroEnRuta f) => <int>[
    for (final PuntoReciclaje p in puntos)
      if (f.incluye(p)) p.id,
  ];

  test('muestra todos, oculta los en ruta o deja solo los de un chofer', () {
    expect(ids(const FiltroEnRuta()), <int>[1, 2, 3]);
    expect(ids(const FiltroEnRuta(modo: ModoEnRuta.ocultar)), <int>[1]);
    expect(
      ids(
        const FiltroEnRuta(modo: ModoEnRuta.soloChoferes, choferIds: <int>{7}),
      ),
      <int>[2],
    );
  });

  test('los choferes conservan su orden y el bloqueo nombra la ruta', () {
    expect(choferesEnRuta(puntos).map((a) => a.choferId), <int>[3, 7]);
    expect(puntos[1].enRuta!.bloqueo, 'En la ruta #17 de (Chofer 7)');
  });
}
