import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/abrir_seccion.dart';

import 'package:logistica_camion_front_end/core/config/app_config.dart';

import 'support/admin_harness.dart';
import 'support/ruta_fixture.dart';
import 'support/visual_harness.dart';

/// Pruebas visuales: cada vista se monta en celular (360x800) y escritorio
/// (1280x720), en claro y oscuro, y falla si hay desborde o texto cortado.

http.Response _datos(String metodo, String ruta) {
  if (ruta == '/geocodificacion/inversa') {
    return jsonResponse(<String, Object?>{
      'data': <String, Object?>{
        'encontrado': true,
        'nombre': 'Plaza Aníbal Pinto',
        'direccion': 'Claro Solar 831, Temuco',
        'desde_cache': false,
      },
    });
  }
  if (ruta == '/gps/flota') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 1,
          'patente': 'KJTR-21',
          'marca': 'Hino',
          'modelo': '500 Serie Larga',
          'estado_operativo': 'en_ruta',
          'en_ruta': true,
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
            'avatar': <String, Object?>{
              'peinado': 'corto',
              'color_pelo': 'castano',
              'tono_piel': 'medio_claro',
              'lentes': true,
            },
          },
          'posicion': <String, Object?>{
            'latitud': -38.738,
            'longitud': -72.592,
          },
          'velocidad_kmh': 28.0,
          'ultima_actualizacion_gps': '2026-11-21T10:00:00Z',
          'antiguedad_segundos': 8,
          'estado_senal': 'en_linea',
          'ruta_activa': <String, Object?>{
            'id': 10,
            'estado': 'en_curso',
            'paradas_atendidas': 2,
            'paradas_totales': 5,
            'distancia_estimada_km': 6.4,
            'distancia_real_km': 2.3,
          },
        },
        <String, Object?>{
          'id': 2,
          'patente': 'BB2222',
          'marca': 'Isuzu',
          'modelo': 'NPR Compactador',
          'estado_operativo': 'disponible',
          'en_ruta': false,
          'chofer': null,
          'posicion': null,
          'velocidad_kmh': 0.0,
          'ultima_actualizacion_gps': null,
          'antiguedad_segundos': null,
          'estado_senal': 'sin_senal',
          'ruta_activa': null,
        },
      ],
    });
  }
  if (ruta == '/rutas/10/traza') {
    return jsonResponse(<String, Object?>{
      'data': <String, Object?>{
        'ruta_id': 10,
        'estado': 'en_curso',
        'camion': <String, Object?>{'id': 1, 'patente': 'KJTR-21'},
        'chofer': <String, Object?>{
          'id': 7,
          'nombre': 'Pedro Soto Muñoz de la Fuente',
        },
        'distancia_estimada_km': 6.4,
        'distancia_real_km': 2.3,
        'encoded_polyline': null,
        'puntos': <Object?>[
          <String, Object?>{
            'latitud': -38.7655,
            'longitud': -72.5865,
            'velocidad_kmh': 22.0,
            'precision_m': 8.0,
            'capturado_en': '2026-11-21T09:50:00Z',
          },
          <String, Object?>{
            'latitud': -38.738,
            'longitud': -72.592,
            'velocidad_kmh': 28.0,
            'precision_m': 9.0,
            'capturado_en': '2026-11-21T10:00:00Z',
          },
        ],
      },
    });
  }
  if (ruta.startsWith('/kpis/alertas')) {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 'desborde-1',
          'tipo': 'desborde',
          'severidad': 'alta',
          'titulo': 'Punto crónico de desborde: Condominio Los Robles',
          'detalle': 'Superó 2 veces el límite de 12 h lleno en Poniente.',
          'recomendacion': 'Aumentar frecuencia de recolección en este sector.',
          'kpi': 'KPI-05',
        },
      ],
    });
  }
  if (ruta.startsWith('/kpis/dashboard')) {
    return jsonResponse(<String, Object?>{
      'data': <String, Object?>{
        'tiene_valores_referencia': true,
        'parametros': <Object?>[
          <String, Object?>{
            'clave': 'precio_combustible_litro',
            'etiqueta': 'Precio del diésel',
            'descripcion': 'Valor por litro usado para calcular combustible.',
            'valor': 1100,
            'unidad': r'$/L',
            'es_referencia': true,
            'min': 100,
            'max': 5000,
          },
          <String, Object?>{
            'clave': 'limite_velocidad_kmh',
            'etiqueta': 'Límite urbano de velocidad',
            'descripcion': 'Referencia legal urbana de Chile (50 km/h).',
            'valor': 50,
            'unidad': 'km/h',
            'es_referencia': false,
            'min': 20,
            'max': 120,
          },
        ],
        'kpis': <Object?>[
          <String, Object?>{
            'id': 'KPI-01',
            'categoria': 'costos',
            'titulo': 'Costo operativo por punto vaciado',
            'es_proyeccion': false,
            'sin_datos_suficientes': false,
            'mensaje_sin_datos':
                'Aún no hay datos suficientes para este período',
            'valor': 4250,
            'unidad': r'$/punto',
            'valor_formateado': r'$4.250',
            'meta': r'≤ $5.000/punto',
            'meta_numerica': 5000,
            'semaforo': 'cumple',
            'tendencia_pct': -5.2,
            'tendencia_positiva': true,
            'interpretacion':
                'El costo promedio por contenedor vaciado cumple la meta.',
            'como_se_calcula':
                '(Combustible + Arriendo total de flota) ÷ Puntos vaciados.',
            'vistas_disponibles': <String>['linea', 'barras', 'tabla'],
            'series_linea': <Object?>[
              <String, Object?>{'etiqueta': 'oct 2026', 'valor': 4480},
              <String, Object?>{'etiqueta': 'nov 2026', 'valor': 4250},
            ],
            'comparacion_barras': <Object?>[
              <String, Object?>{
                'etiqueta': 'KJTR-21',
                'valor': 4250,
                'unidad': r'$/punto',
                'detalle': '18 puntos',
              },
            ],
            'tabla': <String, Object?>{
              'columnas': <String>['Camión', 'Costo/punto'],
              'filas': <List<String>>[
                <String>['KJTR-21', r'$4.250'],
              ],
            },
            'metricas_usadas': <Object?>[
              <String, Object?>{
                'nombre': 'Precio del diésel',
                'valor': r'$1.100 / L',
                'valor_numerico': 1100,
                'unidad': r'$/L',
                'es_referencia': true,
                'serie': <Object?>[],
              },
            ],
          },
          <String, Object?>{
            'id': 'KPI-04',
            'categoria': 'nivel_servicio',
            'titulo': 'Recolección en el momento justo',
            'es_proyeccion': false,
            'sin_datos_suficientes': false,
            'mensaje_sin_datos':
                'Aún no hay datos suficientes para este período',
            'valor': 84.0,
            'unidad': '%',
            'valor_formateado': '84,0 %',
            'meta': '≥ 80 % entre 70 % y 90 %',
            'meta_numerica': 80,
            'semaforo': 'cumple',
            'tendencia_pct': 3.5,
            'tendencia_positiva': true,
            'interpretacion':
                'La mayoría de los puntos se vacían en su ventana óptima.',
            'como_se_calcula':
                'Puntos vaciados entre 70 % y 90 % ÷ Total de vaciados.',
            'vistas_disponibles': <String>['linea'],
            'series_linea': <Object?>[
              <String, Object?>{'etiqueta': 'nov 2026', 'valor': 84.0},
            ],
            'comparacion_barras': <Object?>[],
            'tabla': <String, Object?>{
              'columnas': <String>[],
              'filas': <Object?>[],
            },
            'metricas_usadas': <Object?>[],
          },
          <String, Object?>{
            'id': 'KPI-09',
            'categoria': 'operacion',
            'titulo': 'Camiones necesarios mañana',
            'es_proyeccion': true,
            'sin_datos_suficientes': false,
            'mensaje_sin_datos':
                'Aún no hay datos suficientes para este período',
            'valor': 2,
            'unidad': 'camiones',
            'valor_formateado': '2 camiones',
            'meta': 'Error histórico ≤ 1 camión',
            'meta_numerica': 2,
            'semaforo': 'cumple',
            'tendencia_pct': null,
            'tendencia_positiva': null,
            'interpretacion':
                'Se estiman 2 camiones para los puntos proyectados mañana.',
            'como_se_calcula':
                'Proyección de puntos ≥ 70 % mañana ÷ Capacidad por ruta.',
            'vistas_disponibles': <String>['tabla'],
            'series_linea': <Object?>[],
            'comparacion_barras': <Object?>[],
            'tabla': <String, Object?>{
              'columnas': <String>['Fecha', 'Proyectados'],
              'filas': <List<String>>[
                <String>['2026-11-22', '2'],
              ],
            },
            'metricas_usadas': <Object?>[],
          },
          <String, Object?>{
            'id': 'KPI-11',
            'categoria': 'choferes',
            'titulo': 'Conducción segura',
            'es_proyeccion': false,
            'sin_datos_suficientes': true,
            'mensaje_sin_datos':
                'Aún no hay datos suficientes para este período',
            'valor': null,
            'unidad': '%',
            'valor_formateado': null,
            'meta': '≥ 95 % dentro de 50 km/h',
            'meta_numerica': 95,
            'semaforo': 'sin_datos',
            'tendencia_pct': null,
            'tendencia_positiva': null,
            'interpretacion': 'Aún no hay datos suficientes para este período',
            'como_se_calcula':
                'Pings GPS dentro de 50 km/h ÷ Total de pings en ruta.',
            'vistas_disponibles': <String>[],
            'series_linea': <Object?>[],
            'comparacion_barras': <Object?>[],
            'tabla': <String, Object?>{
              'columnas': <String>[],
              'filas': <Object?>[],
            },
            'metricas_usadas': <Object?>[],
          },
        ],
      },
    });
  }
  if (ruta == '/rutas') {
    final detalle = rutaActivaJson()['data']!;
    return jsonResponse(<String, Object?>{
      'data': <Object?>[detalle],
    });
  }
  if (ruta.startsWith('/rutas')) {
    return jsonResponse(<String, Object?>{'message': 'Not found'}, 404);
  }
  if (ruta == '/notificaciones/licencias') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 10,
          'motivo': 'Subí un archivo equivocado por error.',
          'estado': 'pendiente',
          'created_at': '2026-11-19T15:00:00Z',
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
            'email': 'pedro.soto.muy.largo@ecoruta.test',
            'licencia_clase': 'A4',
            'licencia_estado': 'pendiente',
            'tiene_archivo': true,
          },
        },
      ],
      'pendientes_revision': <Object?>[
        <String, Object?>{
          'id': 7,
          'user_id': 9,
          'email': 'pedro.soto.muy.largo@ecoruta.test',
          'is_active': true,
          'nombre': 'Pedro Soto Muñoz de la Fuente',
          'licencia_clase': 'A4',
          'disponible': true,
          'licencia': <String, Object?>{
            'estado': 'pendiente',
            'tiene_archivo': true,
            'archivo_nombre': 'hoja_vida_conductor.pdf',
            'subida_en': '2026-11-19T14:30:00Z',
          },
        },
      ],
      'meta': <String, Object?>{
        'pendientes_count': 1,
        'pendientes_revision_count': 1,
        'total_pendientes_count': 2,
      },
    });
  }
  if (ruta == '/notificaciones/reactivaciones') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 20,
          'ciclo_desactivacion': 1,
          'motivo_desactivacion': 'Licencia médica',
          'motivo': 'Ya cuento con alta médica para reincorporarme.',
          'estado': 'pendiente',
          'created_at': '2026-11-19T16:00:00Z',
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
            'email': 'pedro.soto.muy.largo@ecoruta.test',
            'licencia_clase': 'A4',
            'is_active': false,
          },
        },
      ],
      'meta': <String, Object?>{'pendientes_count': 1},
    });
  }
  if (ruta == '/notificaciones/puntos') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 30,
          'nombre': 'Condominio Parque Norte',
          'direccion': 'Av. Rudecindo Ortega 2200, Temuco',
          'tipo_punto': 'condominio',
          'latitud': -38.719,
          'longitud': -72.581,
          'observacion': '40 familias pidieron punto de vidrio y cartón.',
          'estado': 'pendiente',
          'created_at': '2026-11-20T15:00:00Z',
          'chofer': <String, Object?>{
            'id': 7,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
            'email': 'pedro.soto.muy.largo@ecoruta.test',
          },
        },
      ],
      'meta': <String, Object?>{'pendientes_count': 1},
    });
  }
  if (ruta == '/puntos' || ruta == '/chofer/puntos') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 1,
          'nombre': 'Condominio Los Robles de Temuco',
          'direccion': 'Av. Alemania 1050, Sector Poniente',
          'tipo_punto': 'condominio',
          'latitud': -38.7365,
          'longitud': -72.602,
          'porcentaje_llenado': 93,
          'estado_llenado': 'lleno',
          'origen_actualizacion': 'sensor_iot',
          'altura_contenedor_cm': 120.0,
          'tiene_sensor': true,
          'sensor_codigo': 'ESP32-ROBLES',
          'bateria_voltaje': 3.88,
          'activo': true,
          'lecturas': <Object?>[
            <String, Object?>{
              'id': 1,
              'origen': 'sensor_iot',
              'distancia_cm': 8.4,
              'porcentaje_llenado': 93,
              'estado_llenado': 'lleno',
              'bateria_voltaje': 3.88,
              'medido_en': '2026-11-20T17:30:00Z',
            },
          ],
        },
        <String, Object?>{
          'id': 2,
          'nombre': 'Punto Reciclaje Plaza Aníbal Pinto',
          'direccion': 'Prat con Claro Solar',
          'tipo_punto': 'calle',
          'latitud': -38.7397,
          'longitud': -72.5901,
          'porcentaje_llenado': 48,
          'estado_llenado': 'medio',
          'origen_actualizacion': 'manual',
          'altura_contenedor_cm': 120.0,
          'tiene_sensor': false,
          'activo': true,
          'lecturas': <Object?>[],
        },
      ],
    });
  }
  if (ruta == '/puntos/1') {
    return jsonResponse(<String, Object?>{
      'data': <String, Object?>{
        'id': 1,
        'nombre': 'Condominio Los Robles de Temuco',
        'direccion': 'Av. Alemania 1050, Sector Poniente',
        'tipo_punto': 'condominio',
        'latitud': -38.7365,
        'longitud': -72.602,
        'porcentaje_llenado': 93,
        'estado_llenado': 'lleno',
        'origen_actualizacion': 'sensor_iot',
        'altura_contenedor_cm': 120.0,
        'tiene_sensor': true,
        'sensor_codigo': 'ESP32-ROBLES',
        'bateria_voltaje': 3.88,
        'activo': true,
        'lecturas': <Object?>[
          <String, Object?>{
            'id': 1,
            'origen': 'sensor_iot',
            'distancia_cm': 8.4,
            'porcentaje_llenado': 93,
            'estado_llenado': 'lleno',
            'bateria_voltaje': 3.88,
            'medido_en': '2026-11-20T17:30:00Z',
          },
        ],
      },
    });
  }
  if (ruta.endsWith('/licencia/archivo')) {
    return http.Response.bytes(
      '%PDF-1.4\n%%EOF\n'.codeUnits,
      200,
      headers: <String, String>{
        'content-type': 'application/pdf',
        'content-disposition': 'inline; filename="hoja_vida_conductor.pdf"',
      },
    );
  }
  if (ruta == '/sectores') {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 1,
          'nombre': 'S.Martin, Av.Alemania, Thiers, P.Dreves',
          'dias_recoleccion': <int>[4, 5],
          'dias_recoleccion_nombres': <String>['jueves', 'viernes'],
          'activo': true,
        },
        <String, Object?>{
          'id': 2,
          'nombre': 'Labranza',
          'dias_recoleccion': <int>[4],
          'dias_recoleccion_nombres': <String>['jueves'],
          'activo': true,
        },
      ],
    });
  }
  if (ruta.startsWith('/camiones')) {
    return jsonResponse(<String, Object?>{
      'data': <Object?>[
        <String, Object?>{
          'id': 1,
          'patente': 'AA1111',
          'marca': 'Hino',
          'modelo': '500 Serie Larga de Prueba',
          'anio': 2021,
          'capacidad_kg': '8000.00',
          'estado_operativo': 'en_ruta',
          'chofer_actual': <String, Object?>{
            'id': 5,
            'nombre': 'Pedro Soto Muñoz de la Fuente',
          },
        },
        <String, Object?>{
          'id': 2,
          'patente': 'BB2222',
          'marca': 'Isuzu',
          'modelo': 'NPR Compactador',
          'anio': 2022,
          'capacidad_kg': '6500.00',
          'estado_operativo': 'inactivo',
          'motivo_desactivacion': 'Falla mecánica grave / siniestro',
          'desactivado_en': '2026-11-20T12:00:00Z',
          'chofer_actual': null,
        },
      ],
    });
  }
  return jsonResponse(<String, Object?>{
    'data': <Object?>[
      <String, Object?>{
        'id': 7,
        'user_id': 9,
        'email': 'pedro.soto.muy.largo@ecoruta.test',
        'is_active': true,
        'nombre': 'Pedro Soto Muñoz de la Fuente',
        'telefono': '+56912345678',
        'licencia_clase': 'A4',
        'disponible': true,
        'camion_actual': <String, Object?>{'id': 1, 'patente': 'AA1111'},
        'avatar': <String, Object?>{
          'peinado': 'corto',
          'color_pelo': 'castano',
          'tono_piel': 'medio_claro',
          'lentes': true,
        },
        'licencia': <String, Object?>{
          'estado': 'pendiente',
          'tiene_archivo': true,
          'archivo_nombre': 'hoja_vida_conductor.pdf',
          'subida_en': '2026-11-19T14:30:00Z',
          'borrado_habilitado': false,
          'puede_subir': false,
          'bloqueada': true,
        },
      },
      <String, Object?>{
        'id': 8,
        'user_id': 10,
        'email': 'camila.rojas@ecoruta.test',
        'is_active': false,
        'nombre': 'Camila Rojas Díaz',
        'telefono': '+56987654321',
        'licencia_clase': 'A5',
        'disponible': false,
        'motivo_desactivacion': 'Licencia médica',
        'camion_actual': null,
        'avatar': <String, Object?>{
          'peinado': 'ondas',
          'color_pelo': 'pelirrojo',
          'tono_piel': 'claro',
          'lentes': false,
        },
        'licencia': <String, Object?>{
          'estado': 'rechazada',
          'tiene_archivo': false,
          'motivo_rechazo': 'El documento no es la Hoja de Vida del Conductor',
          'rechazada_en': '2026-11-20T14:30:00Z',
          'rechazada_por': <String, Object?>{
            'id': 1,
            'nombre': 'María Administradora',
            'email': 'admin@ecoruta.test',
          },
          'borrado_habilitado': false,
          'puede_subir': true,
          'bloqueada': false,
        },
      },
    ],
  });
}

void main() {
  testVisual('login', (tester, c) async {
    await pumpVisual(tester, c);
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('portal administrador: secciones y mantenedores', (
    tester,
    c,
  ) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final seccion in <String>[
      'Mapa',
      'Rutas',
      'Analítica',
      'Camiones',
      'Choferes',
    ]) {
      await goToSection(tester, seccion);
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
  });

  testVisual('formularios de camión y chofer', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final (seccion, boton) in <(String, String)>[
      ('Camiones', 'Nuevo camión'),
      ('Choferes', 'Nuevo chofer'),
    ]) {
      await goToSection(tester, seccion);
      await tester.tap(find.text(boton));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expectComfortable(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testVisual('mapa con lista de contenedores', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'administrador',
      handler: _datos,
      prefs: <String, Object>{
        'mapa_lista': 'contenedores',
        'mapa_filtro_sector': 'todos',
      },
    );
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('KPI: tablero 11 indicadores y parámetros generales', (
    tester,
    c,
  ) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    await goToSection(tester, 'Analítica');
    expectNoClippedText(tester);
    expectComfortable(tester);

    // Desplegar detalle de una tarjeta KPI y verificar sin recortes ni controles chicos.
    final verDetalle = find.text('Ver detalle').first;
    await tester.ensureVisible(verDetalle);
    await tester.pumpAndSettle();
    await tester.tap(verDetalle);
    await tester.pumpAndSettle();
    expect(find.text('Ocultar detalle'), findsNWidgets(2));
    expectNoClippedText(tester);
    expectComfortable(tester);

    final botonParametros = find.text('Parámetros generales');
    await tester.ensureVisible(botonParametros);
    await tester.pumpAndSettle();
    await tester.tap(botonParametros);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
  });

  testVisual('rutas: ruta generada y detalle', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    await goToSection(tester, 'Rutas');
    // Ruta generada (el camión de prueba está en ruta, así que se usa el
    // detalle de una ruta del listado).
    await tester.ensureVisible(find.text('Ver detalle').first);
    await tester.tap(find.text('Ver detalle').first);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
  });

  testVisual('diálogos de desactivación con motivo', (tester, c) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    for (final (seccion, menuTooltip, primerMotivo, botonConfirmar)
        in <(String, String, String, String)>[
          ('Camiones', 'Más acciones AA1111', 'Venta', 'Dar de baja'),
          (
            'Choferes',
            'Más acciones Pedro Soto Muñoz de la Fuente',
            'Licencia médica',
            'Desactivar',
          ),
        ]) {
      await goToSection(tester, seccion);
      await tester.tap(find.byTooltip(menuTooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dar de baja'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(primerMotivo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Otro').last);
      await tester.pumpAndSettle();
      // Con el mensaje de error visible (caso más alto).
      await tester.tap(find.widgetWithText(FilledButton, botonConfirmar));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expectComfortable(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testVisual('portal chofer: secciones con ruta en curso', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, ruta) => ruta == '/chofer/ruta-activa'
          ? jsonResponse(
              rutaActivaJson(
                estado: 'en_curso',
                paradaDosEstado: 'recolectado',
              ),
            )
          : jsonResponse(<String, Object?>{'message': 'ok'}),
    );
    for (final seccion in <String>['Mi ruta', 'Recolección']) {
      await goToSection(tester, seccion);
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
    // Diálogo para confirmar una recolección.
    await tester.tap(find.text('Recolectado').first);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancelar'),
      ),
    );
    await tester.pumpAndSettle();
  });

  testVisual('portal chofer: ruta planificada y sin ruta', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, _) => jsonResponse(rutaActivaJson()),
    );
    expectNoClippedText(tester);
    expectComfortable(tester);

    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, _) => jsonResponse(<String, Object?>{'data': null}),
    );
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('configuración', (tester, c) async {
    await pumpVisual(tester, c, role: 'chofer');
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    // Las tres opciones de tema se ven completas.
    for (final t in <String>['Claro', 'Oscuro', 'Sistema']) {
      expect(find.text(t), findsOneWidget);
    }
    if (AppConfig.demoMode) {
      final elegirMapa = find.text('Elegir punto en el mapa');
      await tester.ensureVisible(elegirMapa);
      await tester.pumpAndSettle();
      await tester.tap(elegirMapa);
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expectComfortable(tester);
    }
  });

  testVisual('licencia del chofer y notificaciones del administrador', (
    tester,
    c,
  ) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, ruta) {
        if (ruta == '/chofer/licencia') {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'estado': 'pendiente',
              'tiene_archivo': true,
              'archivo_nombre': 'hoja_vida_conductor.pdf',
              'subida_en': '2026-11-19T14:30:00Z',
              'borrado_habilitado': false,
              'puede_subir': false,
              'bloqueada': true,
              'ultima_solicitud': <String, Object?>{
                'id': 10,
                'motivo': 'Subí un archivo equivocado.',
                'estado': 'pendiente',
                'created_at': '2026-11-19T15:00:00Z',
              },
            },
          });
        }
        return jsonResponse(rutaActivaJson());
      },
    );
    await goToSection(tester, 'Mi licencia');
    expectNoClippedText(tester);
    expectComfortable(tester);

    // Panel de notificaciones combinado y diálogo de revisión PDF en el admin.
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    await tester.tap(find.byTooltip('Notificaciones (4 pendientes)'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();

    await goToSection(tester, 'Choferes');
    await tester.tap(find.widgetWithText(FilledButton, 'Licencia').first);
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('chofer con cuenta desactivada', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      prefs: <String, Object>{'auth_is_active': false},
      handler: (_, ruta) {
        if (ruta == '/chofer/estado-cuenta') {
          return jsonResponse(<String, Object?>{
            'data': <String, Object?>{
              'is_active': false,
              'motivo_desactivacion':
                  'Licencia de conducir vencida o suspendida',
              'desactivado_en': '2026-11-19T14:00:00Z',
              'puede_solicitar_reactivacion': false,
              'solicitud_reactivacion': <String, Object?>{
                'id': 20,
                'ciclo_desactivacion': 1,
                'motivo_desactivacion':
                    'Licencia de conducir vencida o suspendida',
                'motivo': 'Ya renové mi licencia clase A4.',
                'estado': 'rechazada',
                'motivo_rechazo': 'Debes adjuntar el comprobante en oficina.',
              },
            },
          });
        }
        return jsonResponse(<String, Object?>{'data': null});
      },
    );
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('chofer: perfil y personalizador de avatar', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, _) => jsonResponse(rutaActivaJson()),
    );
    final perfilMobile = find.byTooltip(
      'Mi perfil: Pedro Ejemplo Soto Muñoz de la Fuente',
    );
    if (perfilMobile.evaluate().isNotEmpty) {
      await tester.tap(perfilMobile);
    } else {
      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Pedro Ejemplo Soto Muñoz de la Fuente'),
        ),
      );
    }
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);

    await tester.tap(find.text('Personalizar mi avatar'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('chofer: panel de notificaciones', (tester, c) async {
    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, ruta) {
        if (ruta == '/chofer/notificaciones') {
          return jsonResponse(<String, Object?>{
            'data': <Object?>[
              <String, Object?>{
                'id': 1,
                'tipo': 'licencia_verificada',
                'titulo': 'Licencia verificada',
                'mensaje': 'Tu Hoja de Vida del Conductor fue verificada por el administrador.',
                'leida': false,
                'created_at': '2026-11-20T13:00:00Z',
              },
              <String, Object?>{
                'id': 2,
                'tipo': 'licencia_desverificada',
                'titulo': 'Verificación de licencia removida',
                'mensaje': 'Tu documento PDF permanece guardado pendiente de revisión.',
                'leida': true,
                'created_at': '2026-11-20T12:00:00Z',
              },
            ],
            'meta': <String, Object?>{'no_leidas_count': 1},
          });
        }
        return jsonResponse(rutaActivaJson());
      },
    );
    await tester.tap(find.byTooltip('Notificaciones (1 sin leer)'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('puntos: detalle admin, nuevo punto y propuesta chofer', (
    tester,
    c,
  ) async {
    await pumpVisual(
      tester,
      c,
      role: 'administrador',
      handler: _datos,
      prefs: <String, Object>{
        'mapa_lista': 'contenedores',
        'mapa_filtro_sector': 'todos',
      },
    );
    await tester.ensureVisible(find.text('Condominio Los Robles de Temuco'));
    await tester.tap(find.text('Condominio Los Robles de Temuco'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Nuevo punto'));
    await tester.tap(find.text('Nuevo punto'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Elegir centro'));
    await tester.tap(find.text('Elegir centro'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancelar'),
      ),
    );
    await tester.pumpAndSettle();

    await pumpVisual(
      tester,
      c,
      role: 'chofer',
      handler: (_, ruta) => ruta == '/chofer/ruta-activa'
          ? jsonResponse(<String, Object?>{'data': null})
          : jsonResponse(<String, Object?>{'data': <Object?>[]}),
    );
    await abrirSeccion(tester, 'Más acciones', visible: 'Proponer nuevo punto');
    await tester.ensureVisible(find.text('Proponer nuevo punto'));
    await tester.tap(find.text('Proponer nuevo punto'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
  });

  testVisual('flota GPS real: detalle de camión y traza en mapa', (
    tester,
    c,
  ) async {
    await pumpVisual(tester, c, role: 'administrador', handler: _datos);
    await tester.ensureVisible(
      find.text('KJTR-21 · Pedro Soto Muñoz de la Fuente'),
    );
    await tester.tap(find.text('KJTR-21 · Pedro Soto Muñoz de la Fuente'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);

    await tester.tap(find.text('Ver traza real'));
    await tester.pumpAndSettle();
    expectNoClippedText(tester);
    expectComfortable(tester);
  });
}
