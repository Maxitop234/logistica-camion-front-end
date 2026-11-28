import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../domain/analisis_importacion.dart';

enum TipoImportacion {
  choferes('choferes'),
  camiones('camiones'),
  puntos('puntos de reciclaje');

  const TipoImportacion(this.etiqueta);

  final String etiqueta;
}

class ArchivoElegido {
  const ArchivoElegido(this.nombre, this.bytes);

  final String nombre;
  final Uint8List bytes;
}

/// Selector de la planilla; las pruebas lo reemplazan.
final seleccionarPlanillaProvider =
    Provider<Future<ArchivoElegido?> Function()>(
      (Ref ref) => () async {
        const grupo = XTypeGroup(
          label: 'Excel o CSV',
          extensions: <String>['xlsx', 'csv'],
        );
        final archivo = await openFile(acceptedTypeGroups: <XTypeGroup>[grupo]);
        return archivo == null
            ? null
            : ArchivoElegido(archivo.name, await archivo.readAsBytes());
      },
    );

class ImportacionesRepository {
  const ImportacionesRepository(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> _enviar(
    TipoImportacion tipo,
    String paso,
    ArchivoElegido archivo,
    Map<String, String> campos,
  ) async {
    final json = await _api.uploadFile(
      '/importaciones/${tipo.name}/$paso',
      field: 'archivo',
      filename: archivo.nombre,
      bytes: archivo.bytes,
      fields: campos,
    ) as Map<String, dynamic>;
    return json['data'] as Map<String, dynamic>;
  }

  Map<String, String> _campos(Map<String, int> mapeo, String sector) =>
      <String, String>{
        if (mapeo.isNotEmpty) 'mapeo': jsonEncode(mapeo),
        if (sector.trim().isNotEmpty) 'sector': sector.trim(),
      };

  Future<AnalisisImportacion> analizar(
    TipoImportacion tipo,
    ArchivoElegido archivo, {
    Map<String, int> mapeo = const <String, int>{},
    String sector = '',
  }) async => AnalisisImportacion.fromJson(
    await _enviar(tipo, 'analizar', archivo, _campos(mapeo, sector)),
  );

  Future<ResultadoImportacion> confirmar(
    TipoImportacion tipo,
    ArchivoElegido archivo, {
    Map<String, int> mapeo = const <String, int>{},
    String sector = '',
    bool geocodificar = false,
  }) async => ResultadoImportacion.fromJson(
    await _enviar(tipo, 'confirmar', archivo, <String, String>{
      ..._campos(mapeo, sector),
      if (geocodificar) 'geocodificar': '1',
    }),
  );
}

final importacionesRepositoryProvider = Provider<ImportacionesRepository>(
  (Ref ref) => ImportacionesRepository(ref.watch(apiClientProvider)),
);
