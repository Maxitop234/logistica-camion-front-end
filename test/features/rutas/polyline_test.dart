// Pruebas de la polilínea sin `dart:io`: corren en la VM y en web
// (`flutter test --platform chrome test/features/rutas/polyline_test.dart`).
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/polyline.dart';

/// Tramo de una ruta real de la demo (Temuco, coordenadas negativas).
const String polilineaTemuco =
    '~krkFbc`zLQFUHSL_@R_@Ti@\\g@`@IFGFIHKJILILMRKVITIXI\\M^Oh@GHGFK?IBKDGH'
    'GHGRAR@RDRHNGVITITGLEHMV';

void main() {
  test('decodifica la polilínea de ejemplo de Google', () {
    final puntos = decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(puntos, hasLength(3));
    expect(puntos[0].latitud, closeTo(38.5, 1e-9));
    expect(puntos[0].longitud, closeTo(-120.2, 1e-9));
    expect(puntos[1].latitud, closeTo(40.7, 1e-9));
    expect(puntos[1].longitud, closeTo(-120.95, 1e-9));
    expect(puntos[2].latitud, closeTo(43.252, 1e-9));
    expect(puntos[2].longitud, closeTo(-126.453, 1e-9));
  });

  test('decodifica una polilínea de Temuco (coordenadas negativas)', () {
    // Reproduce el fallo de «Mi ruta» en web: con `~` en dart2js cada valor
    // negativo salía como entero sin signo de 32 bits (latitudes de decenas
    // de miles de grados) y la capa de la ruta agotaba la memoria de
    // CanvasKit. En la VM esta prueba pasaba igual; en Chrome falla sin el
    // arreglo.
    final puntos = decodePolyline(polilineaTemuco);
    expect(puntos.length, greaterThan(20));
    expect(puntos.first.latitud, closeTo(-38.7656, 1e-3));
    expect(puntos.first.longitud, closeTo(-72.5869, 1e-3));
    for (final p in puntos) {
      expect(p.latitud, inInclusiveRange(-38.8, -38.7));
      expect(p.longitud, inInclusiveRange(-72.7, -72.5));
    }
  });

  test('un valor negativo aislado se decodifica igual en VM y web', () {
    // -0,00001 se codifica como '@' ('?' + 1): 1 → negativo → -1.
    final puntos = decodePolyline('@@');
    expect(puntos.single.latitud, closeTo(-0.00001, 1e-12));
    expect(puntos.single.longitud, closeTo(-0.00001, 1e-12));
  });

  test('una polilínea incompleta lanza FormatException', () {
    expect(() => decodePolyline('_p~iF~'), throwsFormatException);
  });

  test('una coordenada fuera de rango lanza FormatException', () {
    // '_sdpH' suma 50° a la latitud: el segundo punto queda en 100°.
    expect(decodePolyline('_sdpH?').single.latitud, closeTo(50, 1e-9));
    expect(() => decodePolyline('_sdpH?_sdpH?'), throwsFormatException);
  });

  test('un carácter fuera del alfabeto lanza FormatException', () {
    expect(() => decodePolyline('_p~iF ~ps|U'), throwsFormatException);
  });

  test('un valor de más de 32 bits lanza FormatException', () {
    expect(() => decodePolyline('~~~~~~~~?'), throwsFormatException);
  });
}
