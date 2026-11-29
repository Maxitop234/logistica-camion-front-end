/// Respuesta de ejemplo de `GET /api/v1/chofer/ruta-activa`.
Map<String, Object?> rutaActivaJson({
  String estado = 'planificada',
  String paradaDosEstado = 'pendiente',
  bool sinParadas = false,
}) => <String, Object?>{
  'data': <String, Object?>{
    'id': 7,
    'fecha_programada': '2026-11-18',
    'estado': estado,
    'camion': <String, Object?>{'id': 1, 'patente': 'KJTR-21'},
    'distancia_estimada_km': '18.40',
    'duracion_estimada_min': 95,
    'total_puntos_evaluados': 12,
    'puntos_incluidos_count': 3,
    'puntos_excluidos_count': 9,
    'encoded_polyline': null,
    'paradas': sinParadas
        ? <Object?>[]
        : <Object?>[
            // Desordenadas a propósito: la app las ordena por `orden_parada`.
            _parada(
              id: 32,
              orden: 2,
              puntoId: 12,
              nombre: 'Contenedor Feria Pinto · Sector Centro de Temuco',
              lat: '-38.7400000',
              lng: '-72.5850000',
              llenado: 'alto',
              estado: paradaDosEstado,
            ),
            _parada(
              id: 31,
              orden: 1,
              puntoId: 11,
              nombre: 'Condominio Los Pablos',
              lat: '-38.7180000',
              lng: '-72.6050000',
              llenado: 'lleno',
              estado: 'pendiente',
            ),
            _parada(
              id: 33,
              orden: 3,
              puntoId: 13,
              nombre: 'Universidad de La Frontera',
              lat: '-38.7480000',
              lng: '-72.6170000',
              llenado: 'lleno',
              estado: 'pendiente',
            ),
          ],
  },
};

Map<String, Object?> _parada({
  required int id,
  required int orden,
  required int puntoId,
  required String nombre,
  required String lat,
  required String lng,
  required String llenado,
  required String estado,
}) => <String, Object?>{
  'id': id,
  'orden_parada': orden,
  'estado_llenado_inicial': llenado,
  'estado_parada': estado,
  'hora_estimada_llegada': '2026-11-18T09:${10 + orden * 5}:00-03:00',
  'hora_real_recoleccion': estado == 'recolectado'
      ? '2026-11-18T09:20:00-03:00'
      : null,
  'observaciones': null,
  'punto': <String, Object?>{
    'id': puntoId,
    'nombre': nombre,
    'direccion': 'Dirección de prueba $orden, Temuco',
    'latitud': lat,
    'longitud': lng,
  },
};
