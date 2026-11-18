import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'guardar_archivo_io.dart'
    if (dart.library.js_interop) 'guardar_archivo_web.dart'
    as impl;

/// Guarda [bytes] como archivo [nombre] y devuelve un texto para el usuario
/// (dónde quedó). En web lo descarga el navegador; en el teléfono o escritorio
/// se escribe en la carpeta de descargas (o documentos).
typedef GuardarArchivo = Future<String> Function(
  String nombre,
  List<int> bytes,
  String tipo,
);

/// Las pruebas lo reemplazan para no tocar el sistema de archivos.
final guardarArchivoProvider = Provider<GuardarArchivo>(
  (Ref ref) => impl.guardarArchivo,
);
