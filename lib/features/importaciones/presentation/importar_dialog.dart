import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/export/guardar_archivo.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../data/importaciones_repository.dart';
import '../domain/analisis_importacion.dart';

/// Importación en dos pasos: vista previa (mapeo editable) y confirmación.
/// Devuelve `true` si se guardó algo.
Future<bool> showImportarDialog(
  BuildContext context, {
  required TipoImportacion tipo,
}) async =>
    await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => _ImportarDialog(tipo: tipo),
    ) ??
    false;

class _ImportarDialog extends ConsumerStatefulWidget {
  const _ImportarDialog({required this.tipo});

  final TipoImportacion tipo;

  @override
  ConsumerState<_ImportarDialog> createState() => _ImportarDialogState();
}

class _ImportarDialogState extends ConsumerState<_ImportarDialog> {
  static const int _maxFilas = 60;

  final _sector = TextEditingController();
  final Map<String, int> _mapeo = <String, int>{};
  ArchivoElegido? _archivo;
  AnalisisImportacion? _analisis;
  ResultadoImportacion? _resultado;
  String? _credencialesGuardadas;
  bool _geocodificar = false;
  bool _ocupado = false;
  String? _error;

  bool get _esPuntos => widget.tipo == TipoImportacion.puntos;

  @override
  void dispose() {
    _sector.dispose();
    super.dispose();
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      await accion();
    } on ApiException catch (e) {
      _error = e.message;
    }
    if (mounted) {
      setState(() => _ocupado = false);
    }
  }

  Future<void> _elegir() async {
    final archivo = await ref.read(seleccionarPlanillaProvider)();
    if (archivo == null || !mounted) {
      return;
    }
    _archivo = archivo;
    _mapeo.clear();
    _analisis = null;
    await _analizar();
  }

  Future<void> _analizar() => _ejecutar(() async {
    _analisis = await ref
        .read(importacionesRepositoryProvider)
        .analizar(widget.tipo, _archivo!, mapeo: _mapeo, sector: _sector.text);
  });

  Future<void> _confirmar() => _ejecutar(() async {
    final resultado = await ref
        .read(importacionesRepositoryProvider)
        .confirmar(
          widget.tipo,
          _archivo!,
          mapeo: _mapeo,
          sector: _sector.text,
          geocodificar: _geocodificar,
        );
    _resultado = resultado;
    if (resultado.credenciales.isNotEmpty) {
      // Se descargan de inmediato: las contraseñas no se vuelven a mostrar.
      await _guardarCredenciales(resultado.credenciales);
    }
  });

  Future<void> _guardarCredenciales(List<Credencial> credenciales) async {
    _credencialesGuardadas = await ref.read(guardarArchivoProvider)(
      'credenciales_choferes.csv',
      utf8.encode(csvCredenciales(credenciales)),
      'text/csv',
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final analisis = _analisis;
    final resultado = _resultado;

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text('Importar ${widget.tipo.etiqueta}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: <Widget>[
              if (resultado != null)
                ..._resumenFinal(resultado)
              else ...<Widget>[
                const Text(
                  'Elige un archivo .xlsx o .csv. Nada se guarda hasta que '
                  'confirmes.',
                ),
                if (_esPuntos) ...<Widget>[
                  TextField(
                    controller: _sector,
                    decoration: const InputDecoration(
                      labelText: 'Sector (opcional)',
                      helperText:
                          'Sin columna de sector se usa el nombre del archivo',
                      helperMaxLines: 2,
                    ),
                    onSubmitted: (_) => _archivo == null ? null : _analizar(),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Buscar en el mapa las filas sin coordenadas',
                    ),
                    subtitle: const Text(
                      'Máximo 20 por vez; quedan «por revisar»',
                    ),
                    value: _geocodificar,
                    onChanged: (bool? v) =>
                        setState(() => _geocodificar = v ?? false),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: _ocupado ? null : _elegir,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text(_archivo?.nombre ?? 'Elegir archivo'),
                ),
                if (_ocupado) const LinearProgressIndicator(),
                if (analisis != null) ..._vistaPrevia(analisis),
              ],
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(fontSize: 14, color: scheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _ocupado
              ? null
              : () => Navigator.of(context).pop(resultado != null),
          child: Text(resultado == null ? 'Cancelar' : 'Cerrar'),
        ),
        if (resultado == null)
          FilledButton(
            onPressed: _ocupado || analisis == null || analisis.importables == 0
                ? null
                : _confirmar,
            child: Text(
              analisis == null
                  ? 'Importar'
                  : 'Importar ${analisis.importables} fila(s)',
            ),
          ),
      ],
    );
  }

  List<Widget> _vistaPrevia(AnalisisImportacion a) => <Widget>[
    Text(
      '${a.validas} válida(s) · ${a.sinUbicacion} sin ubicación · '
      '${a.duplicadas} duplicada(s) · ${a.errores} con error',
      style: const TextStyle(fontWeight: FontWeight.w800),
    ),
    if (a.sectoresNuevos.isNotEmpty)
      Text(
        'Se crearán estos sectores, sin días de recolección: '
        '${a.sectoresNuevos.join(', ')}.',
      ),
    const Text(
      'Columnas detectadas (puedes cambiarlas)',
      style: TextStyle(fontWeight: FontWeight.w800),
    ),
    for (final CampoImportable c in a.campos)
      EcoSelectField<int>(
        label: c.obligatorio ? '${c.etiqueta} *' : c.etiqueta,
        value: c.columna ?? -1,
        options: <int, String>{
          -1: 'No usar',
          for (var i = 0; i < a.columnas.length; i++) i: a.columnas[i],
        },
        onChanged: (int v) {
          _mapeo[c.clave] = v;
          _analizar();
        },
      ),
    for (final FilaImportada f in a.filas.take(_maxFilas))
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(switch (f.estado) {
          'valida' => Icons.check_circle_outline_rounded,
          'sin_ubicacion' => Icons.location_off_outlined,
          'duplicada' => Icons.copy_all_rounded,
          _ => Icons.error_outline_rounded,
        }),
        title: Text(f.titulo.isEmpty ? '(sin datos)' : f.titulo),
        subtitle: Text(
          <String>[
            'Línea ${f.linea}: ${switch (f.estado) {
              'valida' => 'válida',
              'sin_ubicacion' => 'sin ubicación',
              'duplicada' => 'duplicada',
              _ => 'con error',
            }}',
            ...f.mensajes,
          ].join('\n'),
        ),
      ),
    if (a.filas.length > _maxFilas)
      Text('Se muestran $_maxFilas de ${a.filas.length} filas.'),
  ];

  List<Widget> _resumenFinal(ResultadoImportacion r) => <Widget>[
    Text(
      '${r.creados} registro(s) creado(s) · ${r.sinUbicacion} sin ubicación · '
      '${r.omitidos} omitido(s).',
      style: const TextStyle(fontWeight: FontWeight.w800),
    ),
    if (r.sinUbicacion > 0)
      const Text('Ubica los pendientes desde el Mapa, en «Sin ubicación».'),
    if (r.credenciales.isNotEmpty) ...<Widget>[
      Text(
        'Las contraseñas temporales se entregan solo ahora, en un archivo. '
        'Cada chofer deberá cambiarla al ingresar.\n'
        '${_credencialesGuardadas ?? ''}',
      ),
      OutlinedButton.icon(
        onPressed: () => _guardarCredenciales(r.credenciales),
        icon: const Icon(Icons.download_rounded),
        label: const Text('Descargar credenciales'),
      ),
    ],
  ];
}
