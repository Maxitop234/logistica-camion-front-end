import 'ruta_activa.dart';

/// Decodifica una polilínea codificada de Google Maps Platform
/// (`encoded_polyline` de la ruta) en su lista de coordenadas.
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
      b = encoded.codeUnitAt(indice++) - 63;
      resultado |= (b & 0x1f) << desplazamiento;
      desplazamiento += 5;
    } while (b >= 0x20);
    // No usar `~`: en web (dart2js) devuelve un entero sin signo de 32 bits y
    // las coordenadas negativas (todo Temuco) salen fuera de rango.
    return (resultado & 1) != 0 ? -(resultado >> 1) - 1 : resultado >> 1;
  }

  while (indice < encoded.length) {
    lat += siguienteValor();
    lng += siguienteValor();
    puntos.add(GeoPunto(lat / 1e5, lng / 1e5));
  }
  return puntos;
}
