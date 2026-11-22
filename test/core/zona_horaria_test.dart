import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/format/zona_horaria.dart';

void main() {
  test(
    'entre las 21:00 y las 23:59 de Chile el día sigue siendo el de Chile',
    () {
      // 22:30 del 22-11-2026 en Chile (UTC-3) = 01:30 UTC del día 23.
      final noche = DateTime.utc(2026, 11, 23, 1, 30);
      expect(hoyNegocio(noche), DateTime(2026, 11, 22));
      expect(aHoraSantiago(noche).hour, 22);

      // 23:59 de Chile y medianoche.
      expect(
        hoyNegocio(DateTime.utc(2026, 11, 23, 2, 59)),
        DateTime(2026, 11, 22),
      );
      expect(hoyNegocio(DateTime.utc(2026, 11, 23, 3)), DateTime(2026, 11, 23));
    },
  );

  test('en invierno el desfase es UTC-4', () {
    // 23:59 del 15-07-2026 en Chile = 03:59 UTC del 16.
    expect(hoyNegocio(DateTime.utc(2026, 7, 16, 3, 59)), DateTime(2026, 7, 15));
    expect(hoyNegocio(DateTime.utc(2026, 7, 16, 4)), DateTime(2026, 7, 16));
  });

  test(
    'el cambio de horario de 2026 es el 6 de septiembre y el 5 de abril',
    () {
      expect(desfaseSantiagoHoras(DateTime.utc(2026, 9, 6, 3, 59)), -4);
      expect(desfaseSantiagoHoras(DateTime.utc(2026, 9, 6, 4)), -3);
      expect(desfaseSantiagoHoras(DateTime.utc(2027, 4, 4, 2, 59)), -3);
      expect(desfaseSantiagoHoras(DateTime.utc(2027, 4, 4, 3)), -4);
      // 2026: primer sábado de abril es el 4 → cambio el domingo 5.
      expect(desfaseSantiagoHoras(DateTime.utc(2026, 4, 5, 2, 59)), -3);
      expect(desfaseSantiagoHoras(DateTime.utc(2026, 4, 5, 3)), -4);
    },
  );
}
