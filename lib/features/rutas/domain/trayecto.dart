import 'ruta_activa.dart';

/// Origen y destino que elige el administrador. Sin [origen] la ruta sale
/// desde el GPS del chofer; sin [destino] termina en la planta.
class Trayecto {
  const Trayecto({this.origen, this.destino});

  final GeoPunto? origen;
  final GeoPunto? destino;

  /// Campos del cuerpo; los valores por defecto del servidor no se envían.
  Map<String, Object?> toJson() => <String, Object?>{
    if (origen case final GeoPunto o) 'origen': _manual(o),
    if (destino case final GeoPunto d) 'destino': _manual(d),
  };

  static Map<String, Object?> _manual(GeoPunto p) => <String, Object?>{
    'tipo': 'manual',
    'latitud': p.latitud,
    'longitud': p.longitud,
  };

  /// Identifica el trayecto (para saber si hay que recalcular).
  String get clave =>
      '${origen?.latitud},${origen?.longitud};'
      '${destino?.latitud},${destino?.longitud}';
}

/// Origen o destino guardado en una ruta (`origen` / `destino` de la API).
class ExtremoRuta {
  const ExtremoRuta({required this.tipo, this.punto, this.nombre});

  /// `null` si la ruta no lo informa (rutas antiguas).
  static ExtremoRuta? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      return null;
    }
    final lat = json['latitud'];
    final lng = json['longitud'];
    return ExtremoRuta(
      tipo: json['tipo'] as String? ?? 'planta',
      punto: lat is num && lng is num
          ? GeoPunto(lat.toDouble(), lng.toDouble())
          : null,
      nombre: json['nombre'] as String?,
    );
  }

  /// `gps`, `manual` o `planta`.
  final String tipo;

  /// `null` mientras se espera el GPS del chofer.
  final GeoPunto? punto;
  final String? nombre;

  Map<String, Object?> toJson() => <String, Object?>{
    'tipo': tipo,
    'latitud': punto?.latitud,
    'longitud': punto?.longitud,
    'nombre': nombre,
  };
}
