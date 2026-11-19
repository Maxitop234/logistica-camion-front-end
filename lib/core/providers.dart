import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Archivo PDF elegido desde el dispositivo del usuario.
class PdfSeleccionado {
  const PdfSeleccionado({required this.nombre, required this.bytes});

  final String nombre;
  final Uint8List bytes;
}

typedef SeleccionarPdf = Future<PdfSeleccionado?> Function();

typedef PdfViewerBuilder =
    Widget Function(BuildContext context, Uint8List bytes, String sourceName);

/// Instancia de [SharedPreferences]; se inyecta en `main()` con `overrideWithValue`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) =>
      throw UnimplementedError('sharedPreferencesProvider sin override'),
);

/// Cliente HTTP compartido; los tests lo reemplazan por un `MockClient`.
final httpClientProvider = Provider<http.Client>((Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// Proveedor de teselas del mapa; `null` usa el `NetworkTileProvider` por
/// defecto de `flutter_map` (compatible con Web, Linux y móvil). Los tests lo
/// reemplazan por un proveedor en memoria sin peticiones HTTP.
final mapTileProviderProvider = Provider<TileProvider?>((Ref ref) => null);

/// Selector multiplataforma de archivos PDF (`file_selector`).
/// En pruebas se sobreescribe para no abrir diálogos del sistema operativo.
final seleccionarPdfProvider = Provider<SeleccionarPdf>(
  (Ref ref) => () async {
    const grupoPdf = XTypeGroup(
      label: 'Documentos PDF',
      extensions: <String>['pdf'],
      mimeTypes: <String>['application/pdf'],
      uniformTypeIdentifiers: <String>['com.adobe.pdf'],
    );
    final archivo = await openFile(
      acceptedTypeGroups: const <XTypeGroup>[grupoPdf],
    );
    if (archivo == null) {
      return null;
    }
    final bytes = await archivo.readAsBytes();
    final nombre = archivo.name.trim().isEmpty
        ? 'hoja_vida_conductor.pdf'
        : archivo.name.trim();
    return PdfSeleccionado(nombre: nombre, bytes: bytes);
  },
);

/// Constructor opcional de visor PDF; `null` usa `pdfrx` en producción.
/// Los tests lo sobreescriben para evitar dependencias nativas de PDFium.
final pdfViewerBuilderProvider = Provider<PdfViewerBuilder?>((Ref ref) => null);
