import '../../rutas/domain/polyline.dart';
import '../../rutas/domain/ruta_activa.dart';

/// Motivos rápidos que el chofer puede indicar (siempre opcionales).
enum MotivoDesvio {
  calleOtroSentido('calle_otro_sentido', 'Calle en otro sentido'),
  calleCerrada('calle_cerrada_obras', 'Calle cerrada / en obras'),
  noPasaCamion('no_pasa_camion', 'No pasa el camión'),
  atajo('atajo_mas_rapido', 'Atajo más rápido'),
  otro('otro', 'Otro');

  const MotivoDesvio(this.codigo, this.etiqueta);

  final String codigo;
  final String etiqueta;

  static MotivoDesvio? desdeCodigo(String? codigo) {
    for (final MotivoDesvio m in MotivoDesvio.values) {
      if (m.codigo == codigo) {
        return m;
      }
    }
    return null;
  }
}

List<GeoPunto> _decodificar(String? codificada) {
  if (codificada == null || codificada.isEmpty) {
    return const <GeoPunto>[];
  }
  try {
    return decodePolyline(codificada);
  } on FormatException {
    return const <GeoPunto>[];
  }
}

/// Tramo en que el camión se salió de la ruta planificada
/// (`GET /rutas/{id}/desvios` y `GET /chofer/desvios`).
class DesvioRuta {
  const DesvioRuta({
    required this.id,
    required this.rutaId,
    required this.inicio,
    required this.fin,
    required this.distanciaM,
    required this.maxSeparacionM,
    required this.real,
    required this.planificada,
    this.motivo,
    this.motivoTexto,
    this.revisado = false,
  });

  factory DesvioRuta.fromJson(Map<String, dynamic> json) => DesvioRuta(
    id: json['id'] as int,
    rutaId: json['ruta_id'] as int,
    inicio: DateTime.parse(json['inicio_en'] as String),
    fin: DateTime.parse(json['fin_en'] as String),
    distanciaM: (json['distancia_m'] as num?)?.toInt() ?? 0,
    maxSeparacionM: (json['max_separacion_m'] as num?)?.toInt() ?? 0,
    real: _decodificar(json['geometria_real'] as String?),
    planificada: _decodificar(json['geometria_planificada'] as String?),
    motivo: MotivoDesvio.desdeCodigo(json['motivo_codigo'] as String?),
    motivoTexto: json['motivo_texto'] as String?,
    revisado: json['revisado_en'] != null,
  );

  final int id;
  final int rutaId;
  final DateTime inicio;
  final DateTime fin;
  final int distanciaM;
  final int maxSeparacionM;
  final List<GeoPunto> real;
  final List<GeoPunto> planificada;
  final MotivoDesvio? motivo;
  final String? motivoTexto;
  final bool revisado;
}

/// Tramo con desvíos repetidos (`GET /desvios/calles-problematicas`).
class CalleProblematica {
  const CalleProblematica({
    required this.clave,
    required this.cantidad,
    required this.rutasDistintas,
    required this.choferesDistintos,
    required this.ultimaVez,
    required this.sinMotivo,
    required this.motivos,
    required this.comentarios,
    required this.planificada,
    required this.real,
  });

  factory CalleProblematica.fromJson(Map<String, dynamic> json) {
    final motivos = <MotivoDesvio, int>{};
    (json['motivos'] as Map<String, dynamic>? ?? <String, dynamic>{}).forEach((
      String k,
      Object? v,
    ) {
      final m = MotivoDesvio.desdeCodigo(k);
      if (m != null) {
        motivos[m] = (v! as num).toInt();
      }
    });
    return CalleProblematica(
      clave: json['clave_tramo'] as String,
      cantidad: (json['cantidad'] as num).toInt(),
      rutasDistintas: (json['rutas_distintas'] as num?)?.toInt() ?? 0,
      choferesDistintos: (json['choferes_distintos'] as num?)?.toInt() ?? 0,
      ultimaVez: DateTime.parse(json['ultima_vez'] as String),
      sinMotivo: (json['sin_motivo'] as num?)?.toInt() ?? 0,
      motivos: motivos,
      comentarios: <String>[
        for (final Object? c
            in json['comentarios'] as List<dynamic>? ?? <Object?>[])
          c! as String,
      ],
      planificada: _decodificar(json['geometria_planificada'] as String?),
      real: _decodificar(json['geometria_real'] as String?),
    );
  }

  final String clave;
  final int cantidad;
  final int rutasDistintas;
  final int choferesDistintos;
  final DateTime ultimaVez;
  final int sinMotivo;
  final Map<MotivoDesvio, int> motivos;
  final List<String> comentarios;
  final List<GeoPunto> planificada;
  final List<GeoPunto> real;
}
