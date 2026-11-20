import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'pump_app.dart';

bool _fuentesCargadas = false;

/// Carga Roboto (viene con el SDK de Flutter) para que los textos midan como
/// en un dispositivo real. Sin esto las pruebas usan la fuente de cuadrados
/// (Ahem), que es el doble de ancha y da falsos "textos cortados".
Future<void> _cargarFuentes() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final raiz = Platform.environment['FLUTTER_ROOT'];
  if (raiz == null) {
    return;
  }
  final carpeta = '$raiz/bin/cache/artifacts/material_fonts';
  final cargador = FontLoader('Roboto');
  for (final f in <String>['Regular', 'Medium', 'Bold']) {
    final archivo = File('$carpeta/Roboto-$f.ttf');
    if (archivo.existsSync()) {
      cargador.addFont(
        archivo.readAsBytes().then((b) => ByteData.sublistView(b)),
      );
    }
  }
  await cargador.load();
}

/// Una combinación de tamaño de pantalla y tema para las pruebas visuales.
class VisualCase {
  const VisualCase(this.name, this.size, {required this.dark});

  final String name;
  final Size size;
  final bool dark;

  /// Valor de `theme_mode` en SharedPreferences.
  String get themeMode => dark ? 'dark' : 'light';
}

/// Celular pequeño (360x800) y escritorio (1280x720), en claro y oscuro.
const List<VisualCase> visualCases = <VisualCase>[
  VisualCase('celular claro', Size(360, 800), dark: false),
  VisualCase('celular oscuro', Size(360, 800), dark: true),
  VisualCase('escritorio claro', Size(1280, 720), dark: false),
  VisualCase('escritorio oscuro', Size(1280, 720), dark: true),
];

/// Registra un `testWidgets` por cada caso de [visualCases] para probar una
/// vista. Uso para una vista nueva:
///
/// ```dart
/// testVisual('mi vista', (tester, c) async {
///   await pumpVisual(tester, c, role: 'administrador', handler: ...);
///   await goToSection(tester, 'Mi sección');
///   expectNoClippedText(tester);
/// });
/// ```
/// Un desborde (overflow) de Flutter hace fallar la prueba por sí solo;
/// [expectNoClippedText] detecta además el texto cortado con "...".
void testVisual(
  String name,
  Future<void> Function(WidgetTester tester, VisualCase c) body,
) {
  if (!_fuentesCargadas) {
    _fuentesCargadas = true;
    setUpAll(_cargarFuentes);
  }
  for (final c in visualCases) {
    testWidgets('$name · ${c.name}', (tester) => body(tester, c));
  }
}

/// Abre la app en el tamaño y tema de [c]. Con [role] null se ve el login;
/// con 'administrador' o 'chofer' arranca con esa sesión. [handler] responde
/// al backend simulado; [prefs] agrega preferencias (p. ej. zoom).
Future<void> pumpVisual(
  WidgetTester tester,
  VisualCase c, {
  String? role,
  http.Response Function(String metodo, String ruta)? handler,
  Map<String, Object> prefs = const <String, Object>{},
}) async {
  return pumpApp(
    tester,
    size: c.size,
    client: MockClient((http.Request r) async {
      final ruta = r.url.path.replaceFirst('/api/v1', '');
      return handler?.call(r.method, ruta) ?? http.Response('{}', 200);
    }),
    prefs: <String, Object>{
      'theme_mode': c.themeMode,
      if (role != null) ...<String, Object>{
        'auth_token': '1|abc',
        'auth_role': role,
        'auth_email': '$role@ecoruta.test',
        // Nombre largo a propósito: la cabecera no debe cortarlo.
        'auth_nombre': 'Pedro Ejemplo Soto Muñoz de la Fuente',
      },
      ...prefs,
    },
  );
}

/// Va a la sección [label] usando el menú que haya (barra inferior en
/// celular, menú lateral en escritorio).
Future<void> goToSection(WidgetTester tester, String label) async {
  final menu = find.byType(NavigationBar).evaluate().isNotEmpty
      ? find.byType(NavigationBar)
      : find.byType(NavigationRail);
  await tester.tap(find.descendant(of: menu, matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// Falla si algún texto quedó cortado (con "..." por falta de espacio).
void expectNoClippedText(WidgetTester tester) {
  final cortados = <String>[];
  void visitar(RenderObject o) {
    if (o is RenderParagraph && o.didExceedMaxLines) {
      cortados.add(o.text.toPlainText());
    }
    o.visitChildren(visitar);
  }

  visitar(tester.binding.renderViews.first);
  expect(cortados, isEmpty, reason: 'Texto cortado: $cortados');
}

/// Falla si algún texto mide menos de 14 px o algún botón/ícono tocable mide
/// menos de 48 px (medidos en px lógicos de la app, antes de la escala).
void expectComfortable(WidgetTester tester) {
  final chicos = <String>[];
  void visitar(RenderObject o) {
    if (o is RenderParagraph) {
      final estilo = o.text.style;
      final tamano = estilo?.fontSize;
      // Los íconos también son texto (fuente de íconos): no cuentan.
      final esIcono = estilo?.fontFamily?.contains('Icons') ?? false;
      if (!esIcono && tamano != null && tamano < 14) {
        chicos.add('"${o.text.toPlainText()}" $tamano px');
      }
    }
    o.visitChildren(visitar);
  }

  visitar(tester.binding.renderViews.first);
  expect(chicos, isEmpty, reason: 'Texto menor a 14 px: $chicos');

  final botones = <String>[];
  final tocables = find.byWidgetPredicate(
    (w) =>
        w is IconButton ||
        w is TextButton ||
        w is FilledButton ||
        w is OutlinedButton ||
        w is Switch,
  );
  for (final e in tocables.evaluate()) {
    final caja = e.renderObject! as RenderBox;
    if (caja.size.height < 48 || caja.size.width < 48) {
      botones.add('${e.widget.runtimeType} ${caja.size}');
    }
  }
  expect(botones, isEmpty, reason: 'Botón menor a 48 px: $botones');
}
