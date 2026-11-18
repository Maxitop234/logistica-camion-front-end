String _dos(int n) => n.toString().padLeft(2, '0');

/// Hora local `HH:MM`.
String horaCorta(DateTime fecha) {
  final f = fecha.toLocal();
  return '${_dos(f.hour)}:${_dos(f.minute)}';
}

/// Hora local `HH:MM:SS`.
String horaLarga(DateTime fecha) {
  final f = fecha.toLocal();
  return '${horaCorta(f)}:${_dos(f.second)}';
}

/// Fecha `AAAA-MM-DD` del backend a `DD-MM-AAAA`.
String fechaCorta(String iso) {
  final partes = iso.split('T').first.split('-');
  return partes.length == 3 ? '${partes[2]}-${partes[1]}-${partes[0]}' : iso;
}

/// Coordenada con 4 decimales (~10 m).
String coordenada(double lat, double lng) =>
    '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
