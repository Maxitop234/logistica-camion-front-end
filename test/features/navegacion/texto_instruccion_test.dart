import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/navegacion/domain/instrucciones.dart';
import 'package:logistica_camion_front_end/features/navegacion/presentation/paneles_navegacion.dart';

void main() {
  const calles = <String>[
    'Huichahue',
    'Avenida Presidente Manuel Montt Poniente',
    'Calle Doctor Guillermo Mann entre Pasaje Los Notros',
  ];

  // La fuente de las pruebas (Ahem) mide 1 em por letra, el doble que una
  // fuente real: los anchos son el doble de los 260 a 320 px del teléfono.
  for (final calle in calles) {
    for (final ancho in <double>[520, 560, 640]) {
      testWidgets('"$calle" cabe completa en 2 líneas con $ancho px', (
        tester,
      ) async {
        final texto = 'Rotonda: 2.ª salida → $calle';
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: ancho,
                child: TextoEnDosLineas(texto, color: Colors.black),
              ),
            ),
          ),
        );
        final p = tester.renderObject<RenderParagraph>(find.byType(RichText));
        expect(p.didExceedMaxLines, isFalse, reason: 'texto cortado');
        expect(p.size.width, lessThanOrEqualTo(ancho));
        final tamano = tester.widget<Text>(find.byType(Text)).style!.fontSize!;
        expect(tamano, inInclusiveRange(14, 18));
        // Termina en el nombre de la calle (completo o abreviado), no cortado.
        final mostrado = tester.widget<Text>(find.byType(Text)).data!;
        expect(mostrado, anyOf(texto, abreviarTexto(texto)));
      });
    }
  }

  test('abrevia tipos de vía comunes', () {
    expect(
      abreviarTexto('Avenida Presidente Manuel Montt Poniente'),
      'Av. Pdte. Manuel Montt Pte.',
    );
    expect(abreviarTexto('Capitán Pastene'), 'Cap. Pastene');
    expect(abreviarTexto('Generalísimo'), 'Generalísimo');
  });

  test('baja la fuente solo lo necesario y nunca de 14 px', () {
    double t(String s, double ancho) => TextoEnDosLineas.tamanoQueCabe(
      texto: s,
      ancho: ancho,
      maximo: 18,
      minimo: 14,
      maxLineas: 2,
      escala: TextScaler.noScaling,
    );
    expect(t('Sigue recto', 300), 18);
    expect(t('x' * 200, 100), 14);
  });
}
