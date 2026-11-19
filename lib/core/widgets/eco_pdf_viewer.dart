import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../providers.dart';

/// Visor de documentos PDF en memoria (`pdfrx`) compatible con Linux, Web y
/// Android, con controles accesibles (>= 48×48 px) y soporte para tests offline.
class EcoPdfViewer extends ConsumerStatefulWidget {
  const EcoPdfViewer({
    super.key,
    required this.bytes,
    required this.nombre,
    this.alto = 380,
  });

  final Uint8List bytes;
  final String nombre;
  final double alto;

  @override
  ConsumerState<EcoPdfViewer> createState() => _EcoPdfViewerState();
}

class _EcoPdfViewerState extends ConsumerState<EcoPdfViewer> {
  final PdfViewerController _controller = PdfViewerController();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final builderPrueba = ref.watch(pdfViewerBuilderProvider);
    final tamanoKb = (widget.bytes.length / 1024).toStringAsFixed(0);
    final estiloBoton = IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      tapTargetSize: MaterialTapTargetSize.padded,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              color: scheme.surfaceContainer,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: <Widget>[
                  Icon(Icons.picture_as_pdf_rounded, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${widget.nombre} ($tamanoKb KB)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (builderPrueba == null) ...<Widget>[
                    IconButton(
                      tooltip: 'Alejar PDF',
                      style: estiloBoton,
                      icon: const Icon(Icons.zoom_out_rounded),
                      onPressed: () {
                        if (_controller.isReady) {
                          unawaited(_controller.zoomDown());
                        }
                      },
                    ),
                    IconButton(
                      tooltip: 'Acercar PDF',
                      style: estiloBoton,
                      icon: const Icon(Icons.zoom_in_rounded),
                      onPressed: () {
                        if (_controller.isReady) {
                          unawaited(_controller.zoomUp());
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: widget.alto,
              width: double.infinity,
              child: builderPrueba != null
                  ? builderPrueba(
                      context,
                      widget.bytes,
                      '${widget.nombre}_${widget.bytes.length}',
                    )
                  : PdfViewer.data(
                      widget.bytes,
                      sourceName:
                          '${widget.nombre}_${widget.bytes.length}_${identityHashCode(widget.bytes)}',
                      controller: _controller,
                      params: PdfViewerParams(
                        backgroundColor: scheme.surfaceContainerHighest,
                        loadingBannerBuilder:
                            (
                              BuildContext ctx,
                              int bytesDownloaded,
                              int? totalBytes,
                            ) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                        errorBannerBuilder:
                            (
                              BuildContext ctx,
                              Object error,
                              StackTrace? stackTrace,
                              PdfDocumentRef documentRef,
                            ) => Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'No se pudo renderizar la vista previa del PDF.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Theme.of(ctx).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
