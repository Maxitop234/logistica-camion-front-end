import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/camiones/domain/camion.dart';
import 'package:logistica_camion_front_end/features/choferes/domain/chofer.dart';
import 'package:logistica_camion_front_end/features/licencia/domain/licencia_chofer.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/pareja_asignacion.dart';

Camion _camion(int id, {String estado = 'disponible', int? chofer}) => Camion(
  id: id,
  patente: 'P$id',
  marca: 'Hino',
  modelo: '500',
  anio: 2021,
  capacidadKg: 8000,
  estadoOperativo: estado,
  choferId: chofer,
);

Chofer _chofer(
  int id, {
  bool activo = true,
  bool disponible = true,
  int? camion,
  String licencia = 'verificada',
}) => Chofer(
  id: id,
  email: 'c$id@test',
  isActive: activo,
  nombre: 'Chofer $id',
  licenciaClase: 'A4',
  disponible: disponible,
  camionId: camion,
  licencia: LicenciaChofer(estado: licencia, tieneArchivo: true),
);

void main() {
  final camiones = <Camion>[
    _camion(1, chofer: 10),
    _camion(2),
    _camion(3, estado: 'en_ruta'),
    _camion(4, chofer: 13),
  ];
  final choferes = <Chofer>[
    _chofer(10, camion: 1),
    _chofer(11),
    _chofer(12, activo: false),
    _chofer(13, camion: 4, disponible: false),
  ];

  test('chofer con camión: camión fijo y bloqueado', () {
    final p = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.chofer,
      principalId: 10,
    );
    expect(p.camionId, 1);
    expect(p.bloqueado, isTrue);
    expect(p.completa, isTrue);
  });

  test('chofer sin camión: solo camiones disponibles sin chofer', () {
    final p = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.chofer,
      principalId: 11,
      secundarioId: 1,
    );
    expect(p.camiones.map((Camion c) => c.id), <int>[2]);
    expect(p.camionId, isNull, reason: 'un valor no asignable se descarta');
    expect(p.bloqueado, isFalse);
  });

  test('nunca ofrece choferes inactivos o no disponibles ni sus camiones', () {
    final p = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.chofer,
    );
    expect(p.choferes.map((Chofer c) => c.id), <int>[10, 11]);

    final porCamion = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.camion,
    );
    // El camión 4 (chofer no disponible) y el 3 (en ruta) no aparecen.
    expect(porCamion.camiones.map((Camion c) => c.id), <int>[1, 2]);
  });

  test('por camión: con chofer lo fija; libre ofrece choferes sin camión', () {
    final fijo = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.camion,
      principalId: 1,
    );
    expect(fijo.choferId, 10);
    expect(fijo.bloqueado, isTrue);

    final libre = ParejaAsignacion.calcular(
      camiones: camiones,
      choferes: choferes,
      modo: ModoSeleccion.camion,
      principalId: 2,
      secundarioId: 11,
    );
    expect(libre.choferes.map((Chofer c) => c.id), <int>[11]);
    expect(libre.choferId, 11);
    expect(libre.completa, isTrue);
  });

  test(
    'un chofer con la licencia sin verificar no se puede elegir y dice por qué',
    () {
      final p = ParejaAsignacion.calcular(
        camiones: <Camion>[_camion(2)],
        choferes: <Chofer>[
          _chofer(11),
          _chofer(14, licencia: 'pendiente'),
        ],
        modo: ModoSeleccion.chofer,
      );

      expect(p.choferes.map((Chofer h) => h.id), <int>[11]);
      expect(p.choferesOcupados.map(((Chofer, String) t) => t.$1.id), <int>[
        14,
      ]);
      expect(p.choferesOcupados.single.$2, contains('Licencia sin verificar'));
    },
  );
}
