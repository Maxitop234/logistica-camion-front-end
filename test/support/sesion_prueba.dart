import 'package:logistica_camion_front_end/features/auth/data/almacen_sesion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sesión de prueba con almacenamiento seguro en memoria. Un `auth_token`
/// sembrado en SharedPreferences se migra como en la app real.
Future<AlmacenSesion> sesionDePrueba(
  SharedPreferences prefs, {
  AlmacenSeguro? almacen,
}) => AlmacenSesion.cargar(
  almacen: almacen ?? AlmacenSeguroMemoria(),
  prefs: prefs,
);
