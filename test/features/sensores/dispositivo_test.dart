import 'package:flutter_test/flutter_test.dart';
import 'package:logistica_camion_front_end/features/kpis/domain/alerta_kpi.dart';
import 'package:logistica_camion_front_end/features/sensores/domain/dispositivo.dart';

Map<String, Object?> json({String conexion = 'en_linea', Object? lecturas}) =>
    <String, Object?>{
      'id': 3,
      'codigo_hardware': 'ECO-0003',
      'estado': 'activo',
      'estado_conexion': conexion,
      'punto': <String, Object?>{
        'id': 9,
        'nombre': 'Feria Pinto',
        'direccion': 'Av. Barros Arana 1150',
        'porcentaje_llenado': 64,
        'estado_llenado': 'medio',
      },
      'tipo_sensor': 'jsn_sr04t',
      'conectividad': 'wifi',
      'firmware_version': '0.1.0',
      'altura_contenedor_cm': 120.0,
      'distancia_lleno_cm': 25,
      'zona_ciega_cm': 20,
      'intervalo_lectura_seg': 1800,
      'bateria_voltaje': 3.87,
      'bateria_porcentaje': 67,
      'rssi_dbm': -70,
      'minutos_sin_reportar': 95,
      'lecturas_invalidas_seguidas': 1,
      'token_por_retirar': false,
      'es_simulado': true,
      'lecturas': lecturas,
    };

void main() {
  test('Dispositivo.fromJson lee estado, calibración y historial', () {
    final d = Dispositivo.fromJson(
      json(
        lecturas: <Object?>[
          <String, Object?>{
            'valida': false,
            'medido_en': '2026-11-23T14:00:00Z',
            'distancia_cm': 7,
            'porcentaje_llenado': null,
            'motivo': 'zona_ciega',
          },
          <String, Object?>{
            'valida': true,
            'medido_en': '2026-11-23T13:30:00Z',
            'distancia_cm': 61.5,
            'porcentaje_llenado': 62,
          },
        ],
      ),
    );

    expect(d.estadoConexion, EstadoConexion.enLinea);
    expect(d.punto?.nombre, 'Feria Pinto');
    expect(d.alturaContenedorCm, 120);
    expect(d.distanciaLlenoCm, 25);
    expect(d.esSimulado, isTrue);
    expect(d.tipoSensorEtiqueta, 'JSN-SR04T');
    expect(d.lecturas, hasLength(2));
    expect(d.lecturas.first.valida, isFalse);
    expect(d.lecturas.first.motivoEtiqueta, 'Zona ciega');
    expect(d.lecturas.last.porcentajeLlenado, 62);
  });

  test('textos de último reporte y señal', () {
    expect(Dispositivo.fromJson(json()).sinReportarTexto, 'Hace 1 h');
    final nuevo = Dispositivo.fromJson(<String, Object?>{
      ...json(),
      'minutos_sin_reportar': 12,
      'rssi_dbm': -82,
    });
    expect(nuevo.sinReportarTexto, 'Hace 12 min');
    expect(nuevo.senalEtiqueta, 'Débil (-82 dBm)');
    final sin = Dispositivo.fromJson(<String, Object?>{
      ...json(),
      'minutos_sin_reportar': null,
    });
    expect(sin.sinReportarTexto, 'Sin reportar aún');
  });

  test('sin_lecturas y esperando_lectura se interpretan', () {
    final d = Dispositivo.fromJson(<String, Object?>{
      ...json(),
      'estado_conexion': 'esperando_lectura',
      'sin_lecturas': true,
    });
    expect(d.estadoConexion, EstadoConexion.esperandoLectura);
    expect(d.sinLecturas, isTrue);
    expect(Dispositivo.fromJson(json()).sinLecturas, isFalse);
  });

  test('un estado de conexión desconocido cae en pendiente', () {
    expect(EstadoConexion.fromApi('raro'), EstadoConexion.pendiente);
  });

  test('CodigoEtiqueta separa el texto del QR', () {
    final c = CodigoEtiqueta.desdeQr(' ECO-0001|K7QM-2XPD-9F4T ');
    expect(c?.codigoHardware, 'ECO-0001');
    expect(c?.codigo, 'K7QM-2XPD-9F4T');
    expect(CodigoEtiqueta.desdeQr('ECO-0001'), isNull);
    expect(CodigoEtiqueta.desdeQr('ECO-0001|'), isNull);
    expect(CodigoEtiqueta.desdeQr('a|b|c'), isNull);
  });

  test('las alertas de sensores nuevas se agrupan en "Salud de sensores"', () {
    for (final tipo in <String>['lecturas_invalidas', 'sensor_pendiente']) {
      expect(TipoAlerta.fromApi(tipo)?.categoria, CategoriaAlerta.sensores);
    }
  });
}
