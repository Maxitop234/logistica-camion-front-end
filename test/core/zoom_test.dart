import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/core/zoom/zoom_levels.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/pump_app.dart';
import '../support/visual_harness.dart';

import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

const Size _hd = Size(1280, 720);
const Size _fullHd = Size(1920, 1080);

http.Response _vacio(String m, String r) => http.Response('{"data": []}', 200);

Future<void> _abrir(
  WidgetTester tester,
  Size size, {
  String role = 'administrador',
  Map<String, Object> prefs = const <String, Object>{},
}) => pumpApp(
  tester,
  size: size,
  client: MockClient((http.Request r) async => _vacio(r.method, r.url.path)),
  prefs: <String, Object>{
    'auth_token': '1|abc',
    'auth_role': role,
    'auth_email': '$role@ecoruta.test',
    ...prefs,
  },
);

Future<void> _tocar(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

bool _habilitado(WidgetTester tester, String tooltip) =>
    tester
        .widget<IconButton>(
          find.byWidgetPredicate(
            (w) => w is IconButton && w.tooltip == tooltip,
          ),
        )
        .onPressed !=
    null;

/// Sube con el botón + hasta que se desactiva; devuelve los clics hechos.
Future<int> _subirAlMaximo(WidgetTester tester, String tooltip) async {
  var clics = 0;
  while (_habilitado(tester, tooltip)) {
    await _tocar(tester, tooltip);
    clics++;
    expect(clics, lessThan(10));
  }
  return clics;
}

void main() {
  group('reglas del zoom', () {
    test('sube y baja de a 10 dentro de 80-160', () {
      expect(zoomIn(100), 110);
      expect(zoomOut(100), 90);
      expect(zoomIn(zoomMax), zoomMax);
      expect(zoomOut(zoomMin), zoomMin);
      expect(normalizeZoom(103), 100);
    });

    test('el + se desactiva cuando el siguiente nivel ya no cabe', () {
      // 628 de ancho y 388 de alto reales: 120 % deja 323 de alto lógico
      // (cabe), 130 % deja 298 (no cabe).
      const area = Size(628, 388);
      expect(canZoomContentIn(110, area), isTrue);
      expect(canZoomContentIn(120, area), isFalse);
      expect(canZoomContentIn(zoomMax, const Size(5000, 5000)), isFalse);
    });

    test('si la ventana se achica se muestra un nivel menor sin cambiar lo guardado', () {
      expect(effectiveContentZoom(160, const Size(628, 388)), 120);
      expect(effectiveContentZoom(100, const Size(1000, 700)), 100);
    });

    test('el menú respeta el alto y el tope de ancho', () {
      expect(
        menuFits(100, items: 5, availableHeight: 600, windowWidth: 1280),
        isTrue,
      );
      // 5 opciones al 160 % necesitan 486 px de alto: no caben en 400.
      expect(
        menuFits(160, items: 5, availableHeight: 400, windowWidth: 1280),
        isFalse,
      );
      // Ventana de 850: el menú no pasa del 45 % (382 px).
      expect(
        canZoomMenuIn(140, items: 5, availableHeight: 900, windowWidth: 850),
        isFalse,
      );
    });
  });

  group('botones de zoom', () {
    testWidgets('en celular no se muestran', (tester) async {
      await _abrir(tester, const Size(360, 800));
      expect(find.byTooltip('Agrandar vista'), findsNothing);
      expect(find.byTooltip('Agrandar menú'), findsNothing);
    });

    testWidgets('suben, bajan y vuelven al normal, cada escala por separado', (
      tester,
    ) async {
      await _abrir(tester, _hd);
      expect(find.text('100%'), findsNWidgets(2));

      await _tocar(tester, 'Agrandar vista');
      await _tocar(tester, 'Agrandar vista');
      expect(find.text('120%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget); // el menú no cambió

      await _tocar(tester, 'Reducir vista');
      expect(find.text('110%'), findsOneWidget);

      await _tocar(tester, 'Agrandar menú');
      expect(find.text('110%'), findsNWidgets(2));

      await _tocar(tester, 'Restablecer vista');
      expect(find.text('110%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
    });

    testWidgets('se guardan y se recuperan al reabrir', (tester) async {
      await _abrir(tester, _hd);
      await _tocar(tester, 'Agrandar vista');
      await _tocar(tester, 'Agrandar vista');
      await _tocar(tester, 'Agrandar menú');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('zoom_contenido'), 120);
      expect(prefs.getInt('zoom_menu'), 110);

      // Reabrir la app con lo guardado.
      await _abrir(
        tester,
        _hd,
        prefs: <String, Object>{'zoom_contenido': 120, 'zoom_menu': 110},
      );
      expect(find.text('120%'), findsOneWidget);
      expect(find.text('110%'), findsOneWidget);
    });

    testWidgets('el + de la vista se desactiva en el límite', (tester) async {
      await _abrir(tester, const Size(900, 600));
      final clics = await _subirAlMaximo(tester, 'Agrandar vista');
      // Con ese alto de ventana el máximo es 120 %.
      expect(clics, 2);
      expect(find.text('120%'), findsOneWidget);
    });

    testWidgets('el + se recalcula al cambiar el tamaño de la ventana', (
      tester,
    ) async {
      await _abrir(tester, const Size(900, 600));
      await _subirAlMaximo(tester, 'Agrandar vista');
      expect(_habilitado(tester, 'Agrandar vista'), isFalse);

      await tester.binding.setSurfaceSize(_hd);
      await tester.pumpAndSettle();
      expect(_habilitado(tester, 'Agrandar vista'), isTrue);
    });
  });

  group('diálogos y capas', () {
    /// Ancho en pantalla (con todas las escalas) del diálogo "Nuevo camión".
    Future<double> anchoDialogo(WidgetTester tester, int zoom) async {
      // Árbol limpio: si no, se reutiliza el estado de la apertura anterior.
      await tester.pumpWidget(const SizedBox.shrink());
      await _abrir(
        tester,
        _hd,
        prefs: <String, Object>{'zoom_contenido': zoom},
      );
      await goToSection(tester, 'Camiones');
      await tester.tap(find.text('Nuevo camión'));
      await tester.pumpAndSettle();
      // Se mide la tarjeta del diálogo (el AlertDialog ocupa toda la pantalla).
      final dialogo = find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Material),
          )
          .first;
      return tester.getBottomRight(dialogo).dx - tester.getTopLeft(dialogo).dx;
    }

    testWidgets('un diálogo abierto respeta la escala del contenido', (
      tester,
    ) async {
      final normal = await anchoDialogo(tester, 100);
      final ampliado = await anchoDialogo(tester, 140);
      expect(ampliado / normal, closeTo(1.4, 0.02));
    });

    testWidgets(
      'el diálogo también incluye la escala base de pantallas anchas',
      (tester) async {
        // Ancho lógico del diálogo = 480 (contenido) + 2 x 24 (relleno).
        final normal = await anchoDialogo(tester, 100);
        expect(normal, closeTo(528 * 1.15, 1));
      },
    );

    testWidgets('la lista de opciones de un selector sigue el zoom', (
      tester,
    ) async {
      await _abrir(tester, _hd, prefs: <String, Object>{'zoom_contenido': 140});
      await goToSection(tester, 'Choferes');
      await tester.tap(find.text('Nuevo chofer'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Clase de licencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clase de licencia'));
      await tester.pumpAndSettle();
      // Segundo diálogo (la lista) también escalado.
      final lista = find
          .descendant(
            of: find.byType(SimpleDialog),
            matching: find.byType(Material),
          )
          .first;
      expect(lista, findsOneWidget);
      final ancho =
          tester.getBottomRight(lista).dx - tester.getTopLeft(lista).dx;
      expect(ancho, greaterThan(280 * 1.15 * 1.4 - 2));
    });
  });

  group('en el nivel máximo no hay desborde ni texto cortado', () {
    for (final size in <Size>[_hd, _fullHd]) {
      for (final rol in <(String, List<String>)>[
        (
          'administrador',
          <String>['Mapa', 'Rutas', 'Analítica', 'Camiones', 'Choferes'],
        ),
        ('chofer', <String>['Mi ruta', 'Recolección']),
      ]) {
        testWidgets(
          '${rol.$1} a ${size.width.toInt()}x${size.height.toInt()}',
          (tester) async {
            await _abrir(tester, size, role: rol.$1);
            await _subirAlMaximo(tester, 'Agrandar menú');
            await _subirAlMaximo(tester, 'Agrandar vista');
            for (final seccion in rol.$2) {
              await goToSection(tester, seccion);
              expectNoClippedText(tester);
            }
            // Cualquier desborde de Flutter ya hace fallar la prueba.
          },
        );
      }
    }
  });
}
