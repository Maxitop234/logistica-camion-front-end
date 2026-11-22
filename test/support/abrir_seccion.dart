import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Abre una sección plegable de "Mi ruta" (vienen cerradas) si su contenido
/// [visible] aún no se ve.
///
/// Dispara el `onTap` del encabezado en vez de un toque en pantalla: la última
/// sección puede quedar bajo la franja de zoom del escritorio.
Future<void> abrirSeccion(
  WidgetTester tester,
  String titulo, {
  required String visible,
}) async {
  if (find.textContaining(visible).evaluate().isNotEmpty) {
    return;
  }
  final encabezado = find.ancestor(
    of: find.text(titulo),
    matching: find.byType(ListTile),
  );
  tester.widget<ListTile>(encabezado).onTap!();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Pulsa el botón que contiene [texto] sin depender de su posición en pantalla
/// (el último control de la página puede quedar bajo la franja de zoom).
Future<void> pulsarBoton(WidgetTester tester, String texto) async {
  final boton = find.ancestor(
    of: find.text(texto),
    matching: find.byWidgetPredicate((Widget w) => w is ButtonStyleButton),
  );
  (tester.widget<ButtonStyleButton>(boton).onPressed)!();
  await tester.pumpAndSettle();
}
