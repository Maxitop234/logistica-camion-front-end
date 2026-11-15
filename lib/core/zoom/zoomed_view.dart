import 'package:flutter/material.dart';

/// Zoom tipo navegador: [child] se dibuja en un espacio lógico [scale]
/// veces más chico (o más grande) y luego se escala, así TODO (texto, botones,
/// íconos, espacios) crece junto y la vista se reacomoda al espacio lógico que
/// queda; `MediaQuery.size` también se ajusta.
///
/// Con 100 % la estructura es la misma que con otro valor (siempre hay un
/// escalado): así la vista no se vuelve a montar al cambiar de nivel y no
/// pierde estado. Los diálogos viven fuera de este widget y no se escalan.
class ZoomedView extends StatelessWidget {
  const ZoomedView({required this.scale, required this.child, super.key});

  /// Factor de escala (1 = normal, 1.4 = 140 %).
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          return child;
        }
        final zoom = scale;
        final width = constraints.maxWidth / zoom;
        final height = constraints.maxHeight / zoom;
        final media = MediaQuery.of(context);
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width,
            maxWidth: width,
            // Alto mínimo 0: así un contenido corto queda arriba y no centrado.
            minHeight: 0,
            maxHeight: height,
            child: Transform.scale(
              scale: zoom,
              alignment: Alignment.topLeft,
              child: MediaQuery(
                data: media.copyWith(size: Size(width, height)),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
