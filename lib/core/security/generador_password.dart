import 'dart:math';

/// Largo mínimo de contraseña que exige el backend.
const int largoMinimoPassword = 10;

const String _alfabeto =
    'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Genera una contraseña aleatoria legible (sin símbolos ni caracteres
/// ambiguos como `0/O` o `1/l/I`), con minúsculas, mayúsculas y números, usando
/// el generador criptográfico del sistema.
String generarPasswordSegura({int largo = 12, Random? random}) {
  assert(largo >= largoMinimoPassword);
  final azar = random ?? Random.secure();
  final variada = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])');
  String clave;
  do {
    clave = List<String>.generate(
      largo,
      (int _) => _alfabeto[azar.nextInt(_alfabeto.length)],
    ).join();
  } while (!variada.hasMatch(clave));
  return clave;
}

/// Mensaje de validación para una contraseña nueva, o null si es aceptable.
/// El backend además rechaza las contraseñas comunes.
String? validarPasswordNueva(String? valor) {
  if (valor == null || valor.length < largoMinimoPassword) {
    return 'Mínimo $largoMinimoPassword caracteres';
  }
  return null;
}
