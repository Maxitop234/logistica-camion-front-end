import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logistica_camion_front_end/core/export/guardar_archivo.dart';
import 'package:logistica_camion_front_end/features/reportes/domain/reporte.dart';

import '../../support/admin_harness.dart';

const Map<String, Object?> _catalogo = <String, Object?>{
  'data': <Object?>[
    <String, Object?>{
      'clave': 'lecturas',
      'nombre': 'Lecturas',
      'conjunto': 'lecturas',
      'usa_periodo': true,
      'columnas': <String>['Fecha y hora', 'Punto', 'Nivel (%)'],
      'ordenables': <String>['Fecha y hora', 'Nivel (%)'],
      'filtros': <Object?>[
        <String, Object?>{
          'clave': 'origen',
          'etiqueta': 'Origen',
          'tipo': 'seleccion',
          'opciones': <Object?>[
            <String, Object?>{'valor': 'sensor_iot', 'etiqueta': 'Sensor'},
            <String, Object?>{'valor': 'manual', 'etiqueta': 'Manual'},
          ],
        },
        <String, Object?>{
          'clave': 'punto',
          'etiqueta': 'Punto',
          'tipo': 'texto',
          'opciones': <Object?>[],
        },
      ],
    },
    <String, Object?>{
      'clave': 'camiones',
      'nombre': 'Camiones',
      'conjunto': 'camiones',
      'usa_periodo': false,
      'columnas': <String>['ID', 'Patente', 'Arrendado'],
      'ordenables': <String>['Patente'],
      'filtros': <Object?>[
        <String, Object?>{
          'clave': 'arrendado',
          'etiqueta': 'Arrendado',
          'tipo': 'booleano',
          'opciones': <Object?>[],
        },
      ],
    },
  ],
};

Map<String, Object?> _pagina(
  List<String> columnas,
  List<List<Object?>> filas, {
  int pagina = 1,
  int total = 0,
  int ultima = 1,
}) => <String, Object?>{
  'data': <String, Object?>{'columnas': columnas, 'filas': filas},
  'meta': <String, Object?>{
    'pagina': pagina,
    'por_pagina': 50,
    'total': total,
    'ultima_pagina': ultima,
  },
};

http.Response _servidor(String metodo, String ruta) {
  if (ruta == '/reportes') {
    return jsonResponse(_catalogo);
  }
  if (ruta == '/reportes/lecturas') {
    return jsonResponse(
      _pagina(
        <String>['Fecha y hora', 'Punto', 'Nivel (%)'],
        <List<Object?>>[
          <Object?>['2026-11-10T13:00:00Z', 'Punto Plaza', 92],
          <Object?>['2026-11-11T13:00:00Z', 'Punto Feria', null],
        ],
        total: 120,
        ultima: 3,
      ),
    );
  }
  if (ruta == '/reportes/camiones') {
    return jsonResponse(
      _pagina(
        <String>['ID', 'Patente', 'Arrendado'],
        <List<Object?>>[
          <Object?>[1, 'AA1111', true],
        ],
        total: 1,
      ),
    );
  }
  if (ruta == '/exportaciones' || ruta.endsWith('/plantilla')) {
    return http.Response.bytes(
      <int>[1, 2, 3],
      200,
      headers: <String, String>{
        'content-type': 'application/octet-stream',
        'content-disposition': ruta == '/exportaciones'
            ? 'attachment; filename="camiones_filtrado.xlsx"'
            : 'attachment; filename="plantilla_puntos.xlsx"',
      },
    );
  }
  return jsonResponse(<String, Object?>{'data': <Object?>[]});
}

/// Campo de tipo [T] que tiene encima la etiqueta [etiqueta].
Finder _campo<T>(String etiqueta) => find.descendant(
  of: find
      .ancestor(of: find.text(etiqueta), matching: find.byType(Column))
      .first,
  matching: find.byType(T),
);

/// Último pedido a [prefijo] decodificado (ruta y parámetros).
Uri _ultima(RequestLog log, String prefijo) => Uri.parse(
  log.lines.lastWhere((String l) => l.startsWith('GET $prefijo')).substring(4),
);

void main() {
  group('dominio', () {
    test('interpreta el catálogo y la página', () {
      final tablas = (_catalogo['data']! as List<Object?>)
          .cast<Map<String, dynamic>>()
          .map(TablaReporte.fromJson)
          .toList();
      expect(tablas.first.usaPeriodo, isTrue);
      expect(tablas.first.filtros.first.opciones.last.etiqueta, 'Manual');
      expect(tablas.first.filtros.last.tipo, TipoFiltroReporte.texto);
      expect(tablas.last.filtros.single.tipo, TipoFiltroReporte.booleano);

      final vista = VistaPreviaReporte.fromJson(
        _pagina(
          <String>['A'],
          <List<Object?>>[
            <Object?>[1],
            <Object?>[2],
          ],
          total: 102,
        ),
      );
      expect(vista.filas, hasLength(2));
      expect(vista.total, 102);
      expect(vista.incompleta, isTrue);
      final vacia = VistaPreviaReporte.fromJson(const <String, dynamic>{});
      expect(vacia.total, 0);
      expect(vacia.incompleta, isFalse);
    });

    test('arma la consulta con período, filtros y orden', () {
      final tabla = TablaReporte.fromJson(
        (_catalogo['data']! as List<Object?>).first! as Map<String, dynamic>,
      );
      var consulta = ConsultaReporte(
        tabla: tabla,
        desde: DateTime(2026, 11),
        hasta: DateTime(2026, 11, 30),
      ).conFiltro('origen', 'manual').ordenarPor('Nivel (%)');

      expect(consulta.parametros, <String, String>{
        'fecha_inicio': '2026-11-01',
        'fecha_fin': '2026-11-30',
        'filtros[origen]': 'manual',
        'orden': 'Nivel (%)',
        'direccion': 'asc',
      });
      final vistaPrevia = Uri(query: consulta.consultaDeVistaPrevia)
          .queryParameters;
      expect(vistaPrevia, containsPair('pagina', '1'));
      expect(vistaPrevia, containsPair('por_pagina', '20'));

      consulta = consulta.ordenarPor('Nivel (%)');
      expect(consulta.parametros['direccion'], 'desc');
      expect(consulta.conFiltro('origen', '').filtros, isEmpty);
    });

    test('muestra las celdas en formato local', () {
      final local = DateTime.parse('2026-11-10T13:05:00Z').toLocal();
      String dos(int n) => n.toString().padLeft(2, '0');

      expect(textoCeldaReporte(null), '—');
      expect(textoCeldaReporte(true), 'Sí');
      expect(textoCeldaReporte(false), 'No');
      expect(textoCeldaReporte(92), '92');
      expect(textoCeldaReporte(13.25), '13,25');
      expect(textoCeldaReporte(8000.0), '8000');
      expect(textoCeldaReporte('2026-11-05'), '05-11-2026');
      expect(
        textoCeldaReporte('2026-11-10T13:05:00Z'),
        '${dos(local.day)}-${dos(local.month)}-${local.year} '
        '${dos(local.hour)}:${dos(local.minute)}',
      );
      expect(textoCeldaReporte('=HYPERLINK("x")'), '=HYPERLINK("x")');
      expect(textoCeldaReporte('verificada'), 'Verificada');
      expect(textoCeldaReporte('sensor_iot'), 'Sensor iot');
      expect(textoCeldaReporte('en_ruta'), 'En ruta');
      expect(textoCeldaReporte('admin@ecoruta.test'), 'admin@ecoruta.test');
      expect(textoCeldaReporte('AA1111'), 'AA1111');
    });
  });

  group('pantalla', () {
    testWidgets('muestra una vista previa de 20 filas, filtra y ordena', (
      tester,
    ) async {
      final log = await pumpAdminSection(tester, 'Reportes', _servidor);

      expect(find.text('Punto Plaza'), findsOneWidget);
      expect(
        find.text(
          'Vista previa: primeras 2 de 120 filas. Usa «Descargar» para '
          'obtener la tabla completa.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Página siguiente'), findsNothing);
      expect(find.text('Filas por página'), findsNothing);
      final inicial = _ultima(log, '/reportes/lecturas');
      expect(inicial.queryParameters, containsPair('pagina', '1'));
      expect(inicial.queryParameters, containsPair('por_pagina', '20'));
      expect(inicial.queryParameters.keys, contains('fecha_inicio'));

      await tester.tap(_campo<DropdownButtonFormField<String>>('Origen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual').last);
      await tester.pumpAndSettle();
      expect(
        _ultima(log, '/reportes/lecturas').queryParameters,
        containsPair('filtros[origen]', 'manual'),
      );
      expect(find.text('Limpiar filtros'), findsOneWidget);
      expect(find.text('· 1 activo'), findsOneWidget);

      await tester.enterText(_campo<TextField>('Punto'), 'plaza');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        _ultima(log, '/reportes/lecturas').queryParameters,
        containsPair('filtros[punto]', 'plaza'),
      );

      await tester.ensureVisible(find.text('Nivel (%)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nivel (%)'));
      await tester.pumpAndSettle();
      final ordenada = _ultima(log, '/reportes/lecturas').queryParameters;
      expect(ordenada, containsPair('orden', 'Nivel (%)'));
      expect(ordenada, containsPair('direccion', 'asc'));

      await tester.tap(find.text('Limpiar filtros'));
      await tester.pumpAndSettle();
      expect(
        _ultima(log, '/reportes/lecturas').queryParameters.keys,
        isNot(contains('filtros[origen]')),
      );
    });

    testWidgets('cambia de tabla y descarga lo filtrado y las plantillas', (
      tester,
    ) async {
      final guardados = <String>[];
      final log = await pumpAdminSection(
        tester,
        'Reportes',
        _servidor,
        overrides: [
          guardarArchivoProvider.overrideWithValue((nombre, bytes, tipo) async {
            guardados.add(nombre);
            return 'Guardado en Descargas';
          }),
        ],
      );

      expect(find.byType(ChoiceChip), findsNothing);
      await tester.tap(_campo<DropdownButtonFormField<String>>('Tabla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camiones').last);
      await tester.pumpAndSettle();
      expect(find.text('AA1111'), findsOneWidget);
      expect(find.text('Sí'), findsOneWidget);
      expect(find.text('Datos actuales (sin período)'), findsOneWidget);
      // Con todas las filas a la vista no se habla de vista previa.
      expect(find.text('1 fila.'), findsOneWidget);
      expect(
        _ultima(log, '/reportes/camiones').queryParameters.keys,
        isNot(contains('fecha_inicio')),
      );

      await tester.tap(_campo<DropdownButtonFormField<String>>('Arrendado'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Descargar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excel (.xlsx)'));
      await tester.pumpAndSettle();
      final exportacion = _ultima(log, '/exportaciones').queryParameters;
      expect(exportacion, containsPair('tabla', 'camiones'));
      expect(exportacion, containsPair('formato', 'xlsx'));
      expect(exportacion, containsPair('filtros[arrendado]', '0'));
      expect(exportacion.keys, isNot(contains('pagina')));
      expect(guardados.last, 'camiones_filtrado.xlsx');
      expect(find.text('Guardado en Descargas'), findsOneWidget);

      await tester.tap(find.text('Importar'));
      await tester.pumpAndSettle();
      expect(find.text('Importar camiones'), findsOneWidget);
      await tester.tap(find.text('Plantilla de puntos de reciclaje'));
      await tester.pumpAndSettle();
      expect(log.lines.last, 'GET /importaciones/puntos/plantilla');
      expect(guardados.last, 'plantilla_puntos.xlsx');
    });

    testWidgets('sin filas avisa y si falla el catálogo permite reintentar', (
      tester,
    ) async {
      await pumpAdminSection(tester, 'Reportes', (metodo, ruta) {
        if (ruta == '/reportes') {
          return jsonResponse(<String, Object?>{'message': 'Error'}, 500);
        }
        return jsonResponse(<String, Object?>{});
      });
      expect(find.text('Reintentar'), findsOneWidget);
    });

    testWidgets('una página vacía muestra el estado vacío', (tester) async {
      await pumpAdminSection(tester, 'Reportes', (metodo, ruta) {
        if (ruta == '/reportes') {
          return jsonResponse(_catalogo);
        }
        return jsonResponse(
          _pagina(<String>['Fecha y hora'], <List<Object?>>[]),
        );
      });
      expect(
        find.text('No hay filas con este período y estos filtros.'),
        findsOneWidget,
      );
    });
  });
}
