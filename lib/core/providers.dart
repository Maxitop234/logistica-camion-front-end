import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/auth/data/almacen_sesion.dart';
import '../features/driver/data/gps_location_source.dart';
import 'config/app_config.dart';

/// Si la app corre en modo demostración (`--dart-define=APP_DEMO_MODE=true`).
/// Habilita los controles del simulador de sensores; los tests lo sobreescriben.
final modoDemoProvider = Provider<bool>((Ref ref) => AppConfig.demoMode);

/// Archivo PDF elegido desde el dispositivo del usuario.
class PdfSeleccionado {
  const PdfSeleccionado({required this.nombre, required this.bytes});

  final String nombre;
  final Uint8List bytes;
}

typedef SeleccionarPdf = Future<PdfSeleccionado?> Function();

typedef PdfViewerBuilder = Widget Function(
  BuildContext context,
  Uint8List bytes,
  String sourceName,
);

typedef AbrirGpsExterno = Future<bool> Function(
  double latitud,
  double longitud,
  String nombre,
);

/// Instancia de [SharedPreferences]; se inyecta en `main()` con `overrideWithValue`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) =>
      throw UnimplementedError('sharedPreferencesProvider sin override'),
);

/// Token de sesión en almacenamiento seguro; se carga en `main()` (asíncrono)
/// y se inyecta con `overrideWithValue`. Las pruebas usan [AlmacenSeguroMemoria].
final almacenSesionProvider = Provider<AlmacenSesion>(
  (Ref ref) => throw UnimplementedError('almacenSesionProvider sin override'),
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

/// Intervalo de polling automático para detectar rutas nuevas del chofer.
/// `null` lo desactiva (usado en tests para evitar timers pendientes).
final intervaloPollingRutaChoferProvider = Provider<Duration?>(
  (Ref ref) => const Duration(seconds: 15),
);

/// Intervalo de polling del mapa de flota del administrador (≤ 15 s según SLA).
/// `null` lo desactiva (usado en tests para evitar timers pendientes).
final intervaloPollingFlotaProvider = Provider<Duration?>(
  (Ref ref) => const Duration(seconds: 12),
);

/// Intervalo de transmisión GPS del chofer mientras la ruta está `en_curso`.
/// `null` desactiva el temporizador periódico (útil en tests).
final intervaloGpsChoferProvider = Provider<Duration?>(
  (Ref ref) => const Duration(seconds: 10),
);

/// Fuente de ubicación GPS del chofer (`geolocator` en producción; sobreescribible
/// en tests sin canales nativos).
final gpsLocationSourceProvider = Provider<GpsLocationSource>(
  (Ref ref) => const GeolocatorLocationSource(),
);

/// Abre la navegación externa hacia una coordenada (Google Maps / Waze / web)
/// sin costo de API.
final abrirGpsExternoProvider = Provider<AbrirGpsExterno>(
  (Ref ref) => (double latitud, double longitud, String nombre) async {
    final destino =
        '${latitud.toStringAsFixed(6)},${longitud.toStringAsFixed(6)}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destino',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  },
);

/// Abre un enlace de Google Maps (varias paradas) en la app externa. Los tests
/// lo reemplazan para no lanzar nada.
final abrirEnlaceExternoProvider = Provider<Future<bool> Function(Uri)>(
  (Ref ref) =>
      (Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
