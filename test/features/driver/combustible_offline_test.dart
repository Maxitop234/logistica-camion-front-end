import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/combustible/domain/carga_combustible.dart';

void main() {
  test('calcula los litros como monto dividido por precio', () {
    expect(litrosCargados(50000, 1250), 40);
    expect(litrosCargados(null, 1250), isNull);
    expect(litrosCargados(50000, 0), isNull);
  });
}
