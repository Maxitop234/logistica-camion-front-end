import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_map.dart';
import '../../flota/data/flota_repository.dart';
import '../../flota/domain/flota_en_vivo.dart';
import '../../navegacion/domain/geo.dart';
import '../domain/planta.dart';
import '../domain/polyline.dart';
import '../domain/reparto_rutas.dart';
import '../domain/ruta_activa.dart';
import 'mapa_extremos.dart';

/// Última posición conocida de cada camión, solo como referencia visual.
final ultimasPosicionesProvider =
    FutureProvider.autoDispose<Map<int, CamionEnMapa>>((ref) async {
      try {
        final flota = await ref.watch(flotaRepositoryProvider).listarFlota();
        return <int, CamionEnMapa>{
          for (final c in flota)
            if (c.posicion != null) c.id: c,
        };
      } on ApiException {
        return const <int, CamionEnMapa>{};
      }
    });

/// Distancia y duración estimadas, o el aviso de recorrido pendiente.
String medidasDeRuta(EstimacionRuta e) => e.pendiente
    ? 'Recorrido pendiente: se calculará cuando active el GPS · — km, — min'
    : '${e.km.toStringAsFixed(1).replaceAll('.', ',')} km, ${e.minutos} min '
          'estimados';

/// Una ruta propuesta tal como se dibuja.
class RutaEnMapa {
  const RutaEnMapa({
    required this.nombre,
    required this.color,
    required this.puntos,
    required this.estimacion,
    this.origen,
    this.destino,
    this.numero,
  });

  /// De quién es la ruta.
  final String nombre;
  final Color color;

  /// Paradas en orden de visita.
  final List<PuntoPropuesto> puntos;
  final EstimacionRuta estimacion;
  final GeoPunto? origen;

  /// Null: termina en la planta.
  final GeoPunto? destino;

  /// Número de cada marcador; null numera las paradas por su orden.
  final int? numero;

  /// Por calles si el servidor ya respondió; si no, líneas entre paradas. Sin
  /// origen conocido todavía no hay recorrido.
  List<LatLng> get linea {
    if (estimacion.pendiente || puntos.isEmpty) {
      return const <LatLng>[];
    }
    final codificada = estimacion.polilinea;
    final trazado = codificada != null
        ? decodePolyline(codificada)
        : <GeoPunto>[
            if (origen case final GeoPunto o) ...<GeoPunto>[
              o,
              for (final p in puntos) p.posicion,
              destino ?? plantaTerranova,
            ],
          ];
    return <LatLng>[
      for (final GeoPunto p in lineaSegura(trazado))
        LatLng(p.latitud, p.longitud),
    ];
  }
}

/// La última posición de un camión, como referencia.
class CamionDeReferencia {
  const CamionDeReferencia({
    required this.nombre,
    required this.posicion,
    required this.color,
  });

  final String nombre;
  final GeoPunto posicion;
  final Color color;
}

/// Mapa de una propuesta de rutas: paradas numeradas por ruta, disponibles sin
/// asignar en gris, no disponibles atenuados, extremos y recorrido.
class MapaPropuesta extends ConsumerWidget {
  const MapaPropuesta({
    super.key,
    required this.semanticLabel,
    required this.rutas,
    this.sinAsignar = const <PuntoPropuesto>[],
    this.noDisponibles = const <PuntoNoDisponible>[],
    this.referencias = const <CamionDeReferencia>[],
    this.origenGeneral,
    this.destinoGeneral,
    this.onPunto,
    this.accion = '',
    this.claveEncuadre,
    this.expandir = false,
  });

  final String semanticLabel;
  final List<RutaEnMapa> rutas;
  final List<PuntoPropuesto> sinAsignar;
  final List<PuntoNoDisponible> noDisponibles;
  final List<CamionDeReferencia> referencias;
  final GeoPunto? origenGeneral;
  final GeoPunto? destinoGeneral;

  /// Al tocar un punto disponible.
  final ValueChanged<PuntoPropuesto>? onPunto;

  /// Qué pasa al tocarlo, para el tooltip.
  final String accion;
  final Object? claveEncuadre;
  final bool expandir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final tocar = onPunto;
    MapaMarcador marcador(PuntoPropuesto p, RutaEnMapa? r, [int i = 0]) =>
        MapaMarcador(
          posicion: p.posicion,
          descripcion:
              '${p.nombre}: ${r?.nombre ?? 'sin asignar'}'
              '${tocar == null ? '' : '. $accion'}',
          fondo: r?.color ?? scheme.surfaceContainerHighest,
          texto: r == null ? scheme.onSurface : Colors.white,
          borde: r == null ? scheme.outline : Colors.white,
          punteado: r == null,
          etiqueta: r == null ? '–' : '${r.numero ?? i + 1}',
          onTap: tocar == null ? null : () => tocar(p),
        );
    MapaMarcador extremo(GeoPunto p, {required bool destino, String? de}) =>
        marcadorExtremo(
          context,
          p,
          destino: destino,
          de: de,
          lugar: nombreDeLugar(ref, p),
        );
    return EcoMap(
      semanticLabel: semanticLabel,
      expandirAlto: expandir,
      claveEncuadre: claveEncuadre,
      capaRuta: PolylineLayer(
        polylines: <Polyline>[
          for (final r in rutas)
            if (r.linea case final List<LatLng> linea when linea.length > 1)
              Polyline(points: linea, strokeWidth: 4, color: r.color),
        ],
      ),
      marcadores: <MapaMarcador>[
        // Los no disponibles van primero para quedar debajo del resto.
        for (final p in noDisponibles)
          MapaMarcador(
            posicion: p.posicion,
            descripcion: '${p.nombre}: no se puede agregar. ${p.motivo}',
            fondo: scheme.surface,
            texto: scheme.onSurfaceVariant,
            borde: scheme.outlineVariant,
            icono: Icons.block_rounded,
            tenue: true,
          ),
        marcadorPlanta(context),
        if (origenGeneral case final GeoPunto o) extremo(o, destino: false),
        if (destinoGeneral case final GeoPunto d) extremo(d, destino: true),
        for (final r in rutas) ...<MapaMarcador>[
          if (r.origen case final GeoPunto o when o != origenGeneral)
            extremo(o, destino: false, de: r.nombre),
          if (r.destino case final GeoPunto d when d != destinoGeneral)
            extremo(d, destino: true, de: r.nombre),
        ],
        for (final c in referencias)
          MapaMarcador(
            posicion: c.posicion,
            descripcion: 'Última posición conocida de ${c.nombre} (referencia)',
            fondo: scheme.surface,
            texto: c.color,
            borde: c.color,
            punteado: true,
            icono: Icons.location_searching_rounded,
          ),
        for (final p in sinAsignar) marcador(p, null),
        for (final r in rutas)
          for (var i = 0; i < r.puntos.length; i++) marcador(r.puntos[i], r, i),
      ],
    );
  }
}

/// Número de un chofer o de una parada sobre su color.
class NumeroEnColor extends StatelessWidget {
  const NumeroEnColor({super.key, required this.texto, required this.color});

  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 26,
    height: 26,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(
      texto,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// Leyenda de [MapaPropuesta]; [rutas] son las marcas propias de la vista.
class LeyendaPropuesta extends StatelessWidget {
  const LeyendaPropuesta({
    super.key,
    required this.rutas,
    required this.sinAsignar,
    this.hayReferencias = false,
    this.hayNoDisponibles = false,
  });

  final List<(Widget, String)> rutas;

  /// Texto de los puntos en gris.
  final String sinAsignar;
  final bool hayReferencias;
  final bool hayNoDisponibles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget item(Widget marca, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: <Widget>[
        marca,
        Flexible(child: Text(texto, style: const TextStyle(fontSize: 14))),
      ],
    );
    return Semantics(
      container: true,
      label: 'Leyenda del mapa',
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: <Widget>[
          for (final (Widget marca, String texto) in rutas) item(marca, texto),
          item(
            SizedBox.square(
              dimension: 22,
              child: CustomPaint(
                painter: BordePunteado(scheme.outline),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            sinAsignar,
          ),
          if (hayNoDisponibles)
            item(
              Icon(
                Icons.block_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
              'No se puede agregar',
            ),
          item(
            Icon(Icons.factory_rounded, size: 20, color: scheme.secondary),
            'Planta Terranova',
          ),
          item(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.trip_origin_rounded,
                  size: 20,
                  color: context.eco.info,
                ),
                Icon(Icons.flag_rounded, size: 20, color: scheme.primary),
              ],
            ),
            'Origen/Destino elegido',
          ),
          if (hayReferencias)
            item(
              const Icon(Icons.location_searching_rounded, size: 20),
              'Última posición conocida (referencia)',
            ),
        ],
      ),
    );
  }
}
