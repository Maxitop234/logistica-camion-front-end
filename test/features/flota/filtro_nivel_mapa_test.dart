import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/flota/application/filtro_nivel_mapa_notifier.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/punto_reciclaje.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';

PuntoReciclaje _punto({int? porcentaje = 95, bool activo = true}) =>
    PuntoReciclaje.fromJson(<String, dynamic>{
      'id': 1,
      'latitud': -38.7,
      'longitud': -72.6,
      'porcentaje_llenado': porcentaje,
      'activo': activo,
    });

void main() {
  test('por defecto muestra los activos y oculta los desactivados', () {
    const filtro = FiltroNivelMapa();

    expect(filtro.incluye(_punto()), isTrue);
    expect(filtro.incluye(_punto(porcentaje: null)), isTrue);
    expect(filtro.incluye(_punto(activo: false)), isFalse);
  });

  test('combina varios niveles', () {
    const filtro = FiltroNivelMapa(
      niveles: <EstadoLlenado>{EstadoLlenado.lleno, EstadoLlenado.vacio},
    );

    expect(filtro.incluye(_punto()), isTrue);
    expect(filtro.incluye(_punto(porcentaje: 0)), isTrue);
    expect(filtro.incluye(_punto(porcentaje: 50)), isFalse);
    // Sin medición no cuenta como vacío.
    expect(filtro.incluye(_punto(porcentaje: null)), isFalse);
    expect(filtro.incluye(_punto(activo: false)), isFalse);
  });

  test('«Desactivados» solo muestra los desactivados', () {
    const filtro = FiltroNivelMapa(desactivados: true);

    expect(filtro.incluye(_punto(activo: false)), isTrue);
    expect(filtro.incluye(_punto()), isFalse);
  });
}
