import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

/// Código QR dibujado sobre fondo blanco (con margen de silencio) para que
/// cualquier app lo lea, también con el tema oscuro.
class QrView extends StatelessWidget {
  const QrView({required this.datos, this.tamano = 200, super.key});

  final String datos;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final imagen = QrImage(QrCode(payload: QrPayload.fromString(datos)));
    return Semantics(
      label: 'Código QR para la app autenticadora',
      image: true,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(12),
        width: tamano,
        height: tamano,
        child: CustomPaint(painter: _QrPainter(imagen)),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.imagen);

  final QrImage imagen;

  @override
  void paint(Canvas canvas, Size size) {
    final lado = size.shortestSide / imagen.moduleCount;
    final pincel = Paint()..color = Colors.black;
    for (var fila = 0; fila < imagen.moduleCount; fila++) {
      for (var col = 0; col < imagen.moduleCount; col++) {
        if (imagen.isDark(fila, col)) {
          canvas.drawRect(
            Rect.fromLTWH(col * lado, fila * lado, lado + 0.5, lado + 0.5),
            pincel,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.imagen != imagen;
}
