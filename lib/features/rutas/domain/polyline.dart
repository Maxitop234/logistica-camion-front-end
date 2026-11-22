import 'ruta_activa.dart';

/// Decodifica una polilínea codificada de Google Maps Platform
/// (`encoded_polyline` de la ruta) en su lista de coordenadas.
///
/// Lanza [FormatException] si el texto está incompleto, trae un valor que no
/// cabe en 32 bits o produce una coordenada fuera de rango: como cada punto se
/// suma al anterior, un solo valor malo corrompe todo el resto y es mejor
/// descartar la polilínea entera.
List<GeoPunto> decodePolyline(String encoded) {
  final puntos = <GeoPunto>[];
  var indice = 0;
  var lat = 0;
  var lng = 0;

  int siguienteValor() {
    var resultado = 0;
    var desplazamiento = 0;
    int b;
    do {
      if (indice >= encoded.length) {
        throw const FormatException('Polilínea incompleta');
      }
      if (desplazamiento > 25) {
        // Un valor de 32 bits usa a lo sumo 6 trozos de 5 bits; más allá
        // los desplazamientos se comportan distinto en web y en la VM.
        throw const FormatException('Valor de polilínea demasiado largo');
      }
      b = encoded.codeUnitAt(indice++) - 63;
      if (b < 0 || b > 0x3f) {
        throw const FormatException('Carácter inválido en la polilínea');
      }
      resultado |= (b & 0x1f) << desplazamiento;
      desplazamiento += 5;
    } while (b >= 0x20);
    // No usar `~` ni `>>>`: en web (dart2js) operan sobre enteros sin signo
    // de 32 bits y las coordenadas negativas (todo Temuco) salen fuera de
    // rango: miles de grados que la capa de la ruta convertía en millones de
    // flechas hasta agotar la memoria de CanvasKit.
    return (resultado & 1) != 0 ? -(resultado >> 1) - 1 : resultado >> 1;
  }

  while (indice < encoded.length) {
    lat += siguienteValor();
    lng += siguienteValor();
    final punto = GeoPunto(lat / 1e5, lng / 1e5);
    if (punto.latitud.abs() > 90 || punto.longitud.abs() > 180) {
      throw const FormatException('Coordenada fuera de rango');
    }
    puntos.add(punto);
  }
  return puntos;
}
