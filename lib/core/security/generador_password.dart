import 'dart:math';

/// Largo mínimo de contraseña que exige el backend.
const int largoMinimoPassword = 10;

const String _alfabeto =
    'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Genera una contraseña aleatoria segura (sin caracteres ambiguos como
/// `0/O` o `1/l`) con el generador criptográfico del sistema.
String generarPasswordSegura({int largo = 16, Random? random}) {
  final azar = random ?? Random.secure();
  return List<String>.generate(
    largo,
    (int _) => _alfabeto[azar.nextInt(_alfabeto.length)],
  ).join();
}

/// Mensaje de validación para una contraseña nueva, o null si es aceptable.
/// El backend además rechaza las contraseñas comunes.
String? validarPasswordNueva(String? valor) {
  if (valor == null || valor.length < largoMinimoPassword) {
    return 'Mínimo $largoMinimoPassword caracteres';
  }
  return null;
}
