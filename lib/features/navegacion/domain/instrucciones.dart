import 'tramo_navegacion.dart';

/// Ícono de maniobra que dibuja el panel de instrucción.
enum IconoManiobra {
  recto,
  izquierda,
  derecha,
  izquierdaSuave,
  derechaSuave,
  izquierdaFuerte,
  derechaFuerte,
  retorno,
  rotonda,
  incorporacion,
  llegada,
}

IconoManiobra iconoDeManiobra(String tipo, String? modificador) {
  switch (tipo) {
    case 'arrive':
      return IconoManiobra.llegada;
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
    case 'exit roundabout':
    case 'exit rotary':
      return IconoManiobra.rotonda;
    case 'merge':
    case 'on ramp':
      return IconoManiobra.incorporacion;
  }
  return switch (modificador) {
    'left' => IconoManiobra.izquierda,
    'right' => IconoManiobra.derecha,
    'slight left' => IconoManiobra.izquierdaSuave,
    'slight right' => IconoManiobra.derechaSuave,
    'sharp left' => IconoManiobra.izquierdaFuerte,
    'sharp right' => IconoManiobra.derechaFuerte,
    'uturn' => IconoManiobra.retorno,
    _ => IconoManiobra.recto,
  };
}

String _lado(String? modificador) => switch (modificador) {
  'left' => 'a la izquierda',
  'right' => 'a la derecha',
  'slight left' => 'levemente a la izquierda',
  'slight right' => 'levemente a la derecha',
  'sharp left' => 'cerrado a la izquierda',
  'sharp right' => 'cerrado a la derecha',
  _ => '',
};

/// Texto en español de la maniobra que ocurre al comienzo de [paso]
/// (por ejemplo "Gira a la derecha en Av. Alemania").
String textoManiobra(PasoNavegacion paso) {
  final calle = paso.nombreCalle.trim();
  final en = calle.isEmpty ? '' : ' en $calle';
  final lado = _lado(paso.modificador);
  switch (paso.tipo) {
    case 'depart':
      return calle.isEmpty ? 'Comienza el recorrido' : 'Sigue por $calle';
    case 'arrive':
      return 'Llegas a tu destino';
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
      final salida = paso.salidaRotonda;
      if (salida == null) {
        return 'Entra a la rotonda$en';
      }
      // Frase corta: cabe completa en dos líneas aun con calles largas.
      return 'Rotonda: $salida.ª salida${calle.isEmpty ? '' : ' → $calle'}';
    case 'exit roundabout':
    case 'exit rotary':
      return 'Sal de la rotonda$en';
    case 'merge':
      return 'Incorpórate$en';
    case 'on ramp':
      return 'Toma el acceso$en';
    case 'off ramp':
      return 'Toma la salida$en';
    case 'fork':
      return lado.isEmpty ? 'Mantente en tu pista$en' : 'Mantente $lado$en';
    case 'end of road':
      return lado.isEmpty ? 'Gira$en' : 'Al final de la calle gira $lado$en';
  }
  if (paso.modificador == 'uturn') {
    return 'Haz un retorno$en';
  }
  if (paso.modificador == 'straight' || paso.modificador == null) {
    return calle.isEmpty ? 'Sigue recto' : 'Sigue recto por $calle';
  }
  return 'Gira $lado$en';
}

/// Etiqueta corta de una maniobra para el chip "Luego": la calle si la hay,
/// y si no una palabra ("Llegada", "Rotonda", "Retorno", "Gira").
String etiquetaCortaManiobra(PasoNavegacion paso) {
  final calle = paso.nombreCalle.trim();
  if (paso.tipo == 'arrive') {
    return 'Llegada';
  }
  if (calle.isNotEmpty) {
    return calle;
  }
  if (paso.modificador == 'uturn') {
    return 'Retorno';
  }
  return switch (paso.tipo) {
    'roundabout' || 'rotary' || 'roundabout turn' => 'Rotonda',
    'exit roundabout' || 'exit rotary' => 'Salida de rotonda',
    _ => 'Gira',
  };
}

/// Distancia legible para el chofer: "350 m", "1,2 km".
String distanciaLegible(double metros) {
  if (!metros.isFinite) {
    return '—';
  }
  if (metros < 50) {
    return '${metros.round()} m';
  }
  if (metros < 1000) {
    return '${(metros / 10).round() * 10} m';
  }
  return '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Duración legible: "8 min", "1 h 05 min".
String duracionLegible(double segundos) {
  if (!segundos.isFinite) {
    return '—';
  }
  final min = (segundos / 60).ceil().clamp(0, 100000);
  if (min < 60) {
    return '${min < 1 ? 1 : min} min';
  }
  return '${min ~/ 60} h ${(min % 60).toString().padLeft(2, '0')} min';
}

const Map<String, String> _abreviaturas = <String, String>{
  'Avenida': 'Av.',
  'Pasaje': 'Pje.',
  'Presidente': 'Pdte.',
  'Doctor': 'Dr.',
  'General': 'Gral.',
  'Capitán': 'Cap.',
  'Ingeniero': 'Ing.',
  'Carretera': 'Ruta',
  'Camino': 'Cam.',
  'Poniente': 'Pte.',
  'Oriente': 'Ote.',
};

/// Versión abreviada de [texto] para cuando no cabe en la tarjeta de
/// instrucción ("Avenida" → "Av.", "Presidente" → "Pdte.", …).
String abreviarTexto(String texto) {
  var r = texto;
  _abreviaturas.forEach((String largo, String corto) {
    r = r.replaceAll(
      RegExp('(?<!\\p{L})$largo(?!\\p{L})', unicode: true),
      corto,
    );
  });
  return r;
}
