import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/alerta_kpi.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/orden_alertas.dart';

int _n = 0;

AlertaKpi _a(
  TipoAlerta tipo,
  Severidad sev, {
  double gravedad = 0,
  String? titulo,
}) {
  _n++;
  return AlertaKpi(
    id: 'a$_n',
    tipo: tipo,
    severidad: sev,
    titulo: titulo ?? 'Alerta $_n',
    detalle: '',
    recomendacion: '',
    gravedad: gravedad,
  );
}

List<AlertaKpi> _varias(TipoAlerta t, int altas, int medias) => <AlertaKpi>[
  for (var i = 0; i < altas; i++) _a(t, Severidad.alta),
  for (var i = 0; i < medias; i++) _a(t, Severidad.media),
];

List<CategoriaAlerta> _orden(Iterable<AlertaKpi> alertas) => <CategoriaAlerta>[
  for (final SeccionAlertas s in ordenarSecciones(alertas)) s.categoria,
];

void main() {
  group('orden de secciones', () {
    test('primero la mayor proporción de altas: 3 de 3 antes que 4 de 10', () {
      final alertas = <AlertaKpi>[
        ..._varias(TipoAlerta.desborde, 4, 6), // operación: 40 %
        ..._varias(TipoAlerta.sensorSinReporte, 3, 0), // sensores: 100 %
      ];
      expect(_orden(alertas), <CategoriaAlerta>[
        CategoriaAlerta.sensores,
        CategoriaAlerta.operacion,
      ]);
    });

    test('empate de proporción: más altas primero', () {
      final alertas = <AlertaKpi>[
        ..._varias(TipoAlerta.sensorSinReporte, 1, 1), // 50 %, 1 alta
        ..._varias(TipoAlerta.desborde, 2, 2), // 50 %, 2 altas
      ];
      expect(_orden(alertas), <CategoriaAlerta>[
        CategoriaAlerta.operacion,
        CategoriaAlerta.sensores,
      ]);
    });

    test('compara proporciones exactas: 2 de 3 antes que 3 de 5', () {
      final alertas = <AlertaKpi>[
        ..._varias(TipoAlerta.desborde, 3, 2), // 60 %, 3 altas
        ..._varias(TipoAlerta.sensorSinReporte, 2, 1), // 66,7 %, 2 altas
      ];
      expect(_orden(alertas), <CategoriaAlerta>[
        CategoriaAlerta.sensores,
        CategoriaAlerta.operacion,
      ]);
    });

    test('las informativas cuentan en el total de la sección', () {
      final alertas = <AlertaKpi>[
        _a(TipoAlerta.desborde, Severidad.alta),
        _a(TipoAlerta.desborde, Severidad.baja),
        _a(TipoAlerta.desborde, Severidad.baja), // 1 de 3
        ..._varias(TipoAlerta.bateriaBaja, 1, 1), // 1 de 2
      ];
      expect(_orden(alertas), <CategoriaAlerta>[
        CategoriaAlerta.sensores,
        CategoriaAlerta.operacion,
      ]);
    });

    test('sin altas siempre al final, por cantidad de medias', () {
      final alertas = <AlertaKpi>[
        ..._varias(TipoAlerta.desviacionEta, 0, 5), // horas: 5 medias, 0 altas
        ..._varias(TipoAlerta.bateriaBaja, 0, 2), // sensores: 2 medias
        ..._varias(TipoAlerta.desborde, 1, 9), // operación: 10 % pero con alta
      ];
      expect(_orden(alertas), <CategoriaAlerta>[
        CategoriaAlerta.operacion,
        CategoriaAlerta.horas,
        CategoriaAlerta.sensores,
      ]);
    });

    test('omite las secciones vacías y no depende del orden de entrada', () {
      final alertas = <AlertaKpi>[
        ..._varias(TipoAlerta.desborde, 1, 0),
        ..._varias(TipoAlerta.sensorSinReporte, 1, 2),
        ..._varias(TipoAlerta.desviacionEta, 0, 1),
      ];
      final esperado = _orden(alertas);
      expect(esperado, hasLength(3));
      expect(_orden(alertas.reversed), esperado);
      expect(ordenarSecciones(const <AlertaKpi>[]), isEmpty);
      expect(_orden(_varias(TipoAlerta.paradaOmitida, 1, 0)), <CategoriaAlerta>[
        CategoriaAlerta.operacion,
      ]);
    });
  });

  group('orden dentro de la sección', () {
    test('alta antes que media; misma prioridad: más grave primero', () {
      final media9 = _a(TipoAlerta.desviacionEta, Severidad.media, gravedad: 9);
      final alta15 = _a(TipoAlerta.desviacionEta, Severidad.alta, gravedad: 15);
      final alta30 = _a(TipoAlerta.desviacionEta, Severidad.alta, gravedad: 30);
      final media12 = _a(
        TipoAlerta.desviacionEta,
        Severidad.media,
        gravedad: 12,
      );
      final info = _a(TipoAlerta.desviacionEta, Severidad.baja, gravedad: 99);
      final r = ordenarAlertas(<AlertaKpi>[
        media9,
        alta15,
        info,
        media12,
        alta30,
      ]);
      expect(r, <AlertaKpi>[alta30, alta15, media12, media9, info]);
    });

    test('con la misma gravedad ordena por título (resultado estable)', () {
      final b = _a(
        TipoAlerta.desborde,
        Severidad.alta,
        gravedad: 3,
        titulo: 'B',
      );
      final a = _a(
        TipoAlerta.desborde,
        Severidad.alta,
        gravedad: 3,
        titulo: 'A',
      );
      expect(ordenarAlertas(<AlertaKpi>[b, a]), <AlertaKpi>[a, b]);
    });

    test('ordenarSecciones ordena también las alertas de cada sección', () {
      final menos = _a(TipoAlerta.desborde, Severidad.alta, gravedad: 3);
      final mas = _a(TipoAlerta.paradaOmitida, Severidad.alta, gravedad: 5);
      final s = ordenarSecciones(<AlertaKpi>[menos, mas]).single;
      expect(s.alertas, <AlertaKpi>[mas, menos]);
    });
  });

  test('gravedad se lee del JSON y vale 0 si el servidor no la envía', () {
    final base = <String, Object?>{
      'id': 'x',
      'tipo': 'desborde',
      'severidad': 'alta',
      'titulo': 't',
    };
    expect(
      AlertaKpi.fromJson(<String, dynamic>{...base, 'gravedad': 3})!.gravedad,
      3,
    );
    expect(
      AlertaKpi.fromJson(<String, dynamic>{...base, 'gravedad': 2.5})!.gravedad,
      2.5,
    );
    expect(AlertaKpi.fromJson(<String, dynamic>{...base})!.gravedad, 0);
  });
}
