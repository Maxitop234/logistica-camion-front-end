import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> guardarArchivo(
  String nombre,
  List<int> bytes,
  String tipo,
) async {
  Directory? carpeta;
  try {
    carpeta = await getDownloadsDirectory();
  } on UnsupportedError {
    carpeta = null;
  }
  carpeta ??= await getApplicationDocumentsDirectory();
  final archivo = File(p.join(carpeta.path, nombre));
  await archivo.writeAsBytes(bytes, flush: true);
  return 'Reporte guardado en ${archivo.path}';
}
