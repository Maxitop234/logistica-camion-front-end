import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logistica_camion_front_end/core/api/api_client.dart';
import 'package:logistica_camion_front_end/features/puntos/data/sectores_repository.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/punto_reciclaje.dart';
import 'package:logistica_camion_front_end/features/puntos/domain/sector.dart';
import 'package:logistica_camion_front_end/features/rutas/domain/estado_llenado.dart';

Map<String, Object?> _puntoBase(Map<String, Object?> extra) =>
    <String, Object?>{
      'id': 7,
      'nombre': 'Condominio Los Avellanos',
      'direccion': 'Los Avellanos 1554, Temuco',
      'tipo_punto': 'condominio',
      'latitud': -38.749784,
      'longitud': -72.609664,
      ...extra,
    };

void main() {
  test('Sector.fromJson lee dias, conteos y arma la etiqueta con los dias', () {
    final sector = Sector.fromJson(<String, dynamic>{
      'id': 9,
      'nombre': 'Poniente',
      'dias_recoleccion': <int>[1, 3, 5],
      'dias_recoleccion_nombres': <String>['lunes', 'miércoles', 'viernes'],
      'periodicidad_semanal': 3,
      'puntos_esperados': 51,
      'puntos_count': 50,
      'descripcion': null,
      'activo': true,
    });

    expect(sector.id, 9);
    expect(sector.diasRecoleccion, <int>[1, 3, 5]);
    expect(sector.puntosEsperados, 51);
    expect(sector.puntosCount, 50);
    expect(sector.etiqueta, 'Poniente · lunes, miércoles y viernes');
  });

  test(
    'un punto con estado y porcentaje null queda sin medicion, no listo',
    () {
      final punto = PuntoReciclaje.fromJson(
        _puntoBase(<String, Object?>{
          'sector_id': 9,
          'sector': 'Las Quilas, centro',
          'sector_resuelto': 'Las Quilas, centro',
          'estado_llenado': null,
          'porcentaje_llenado': null,
          'estado_vigente': false,
          'requiere_revision': true,
        }),
      );

      expect(punto.sinMedicion, isTrue);
      expect(punto.estadoVigente, isFalse);
      expect(punto.listoParaRecolectar, isFalse);
      expect(punto.sectorId, 9);
      expect(punto.sector, 'Las Quilas, centro');
      expect(punto.requiereRevision, isTrue);
    },
  );

  test('un punto medido conserva su estado y sin sector usa "Sin sector"', () {
    final punto = PuntoReciclaje.fromJson(
      _puntoBase(<String, Object?>{
        'estado_llenado': 'alto',
        'porcentaje_llenado': 78,
        'estado_vigente': true,
      }),
    );

    expect(punto.sinMedicion, isFalse);
    expect(punto.estadoLlenado, EstadoLlenado.alto);
    expect(punto.listoParaRecolectar, isTrue);
    expect(punto.sectorId, isNull);
    expect(punto.sectorResuelto, sinSectorEtiqueta);
  });

  test(
    'SectoresRepository pide solo los activos y descarta los inactivos',
    () async {
      final rutas = <String>[];
      final api = ApiClient(
        client: MockClient((http.Request r) async {
          rutas.add('${r.method} ${r.url.path}?${r.url.query}');
          return http.Response(
            jsonEncode(<String, Object?>{
              'data': <Object?>[
                <String, Object?>{
                  'id': 1,
                  'nombre': 'Labranza',
                  'activo': true,
                },
                <String, Object?>{
                  'id': 2,
                  'nombre': 'Antiguo',
                  'activo': false,
                },
              ],
            }),
            200,
            headers: const <String, String>{'content-type': 'application/json'},
          );
        }),
        token: () => '1|abc',
        onUnauthorized: () {},
      );

      final sectores = await SectoresRepository(api).listarActivos();

      expect(rutas.single, endsWith('/sectores?activo=1'));
      expect(sectores.map((Sector s) => s.nombre), <String>['Labranza']);
    },
  );
}
