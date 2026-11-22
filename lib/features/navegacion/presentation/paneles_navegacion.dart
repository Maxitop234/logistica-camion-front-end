import 'package:flutter/material.dart';

import '../../../core/format/formatos.dart';
import '../../../core/theme/eco_colors.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/navegacion_notifier.dart';
import '../domain/instrucciones.dart';
import '../domain/tramo_navegacion.dart';

/// Ícono Material de cada maniobra.
IconData iconoMaterial(IconoManiobra i) => switch (i) {
  IconoManiobra.recto => Icons.straight_rounded,
  IconoManiobra.izquierda => Icons.turn_left_rounded,
  IconoManiobra.derecha => Icons.turn_right_rounded,
  IconoManiobra.izquierdaSuave => Icons.turn_slight_left_rounded,
  IconoManiobra.derechaSuave => Icons.turn_slight_right_rounded,
  IconoManiobra.izquierdaFuerte => Icons.turn_sharp_left_rounded,
  IconoManiobra.derechaFuerte => Icons.turn_sharp_right_rounded,
  IconoManiobra.retorno => Icons.u_turn_left_rounded,
  IconoManiobra.rotonda => Icons.roundabout_right_rounded,
  IconoManiobra.incorporacion => Icons.merge_rounded,
  IconoManiobra.llegada => Icons.flag_rounded,
};

/// Panel superior tipo navegador: ícono de maniobra, distancia, calle y la
/// maniobra siguiente en pequeño. Texto grande y alto contraste.
class PanelInstruccion extends StatelessWidget {
  const PanelInstruccion({
    super.key,
    required this.nav,
    required this.onReintentar,
  });

  final NavegacionState nav;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fondo = scheme.primary;
    final texto = scheme.onPrimary;
    final tramo = nav.tramo;

    Widget cuerpo;
    if (nav.posicion == null) {
      cuerpo = _Mensaje(
        icono: Icons.gps_not_fixed_rounded,
        titulo: 'Esperando señal GPS…',
        color: texto,
      );
    } else if (nav.llegando) {
      cuerpo = _Mensaje(
        icono: Icons.flag_rounded,
        titulo: 'Llegaste a la parada',
        color: texto,
      );
    } else if (tramo == null) {
      cuerpo = nav.error != null
          ? Row(
              children: <Widget>[
                Expanded(
                  child: _Mensaje(
                    icono: Icons.cloud_off_rounded,
                    titulo: nav.error!,
                    color: texto,
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    backgroundColor: scheme.onPrimary,
                    foregroundColor: scheme.primary,
                  ),
                  onPressed: onReintentar,
                  child: const Text('Reintentar'),
                ),
              ],
            )
          : _Mensaje(
              icono: Icons.alt_route_rounded,
              titulo: 'Calculando ruta…',
              color: texto,
            );
    } else {
      final i = tramo.indicePaso(nav.progresoM);
      final proxima = i + 1 < tramo.pasos.length ? tramo.pasos[i + 1] : null;
      final luego = i + 2 < tramo.pasos.length ? tramo.pasos[i + 2] : null;
      final distancia = tramo.metrosAProximaManiobra(nav.progresoM);
      final aPie = tramo.tieneAccesoAPie && proxima?.tipo == 'arrive';
      final icono = proxima == null
          ? IconoManiobra.llegada
          : iconoDeManiobra(proxima.tipo, proxima.modificador);
      final instruccion = aPie
          ? 'Deja el camión y sigue a pie hasta el contenedor'
          : (proxima == null ? 'Llegas a tu destino' : textoManiobra(proxima));
      cuerpo = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: texto.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconoMaterial(icono), size: 36, color: texto),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      distanciaLegible(distancia),
                      style: TextStyle(
                        color: texto,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1.0,
                      ),
                    ),
                    TextoEnDosLineas(instruccion, color: texto),
                  ],
                ),
              ),
            ],
          ),
          if (luego != null) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: texto.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'Luego',
                        style: TextStyle(color: texto, fontSize: 14),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        iconoMaterial(
                          iconoDeManiobra(luego.tipo, luego.modificador),
                        ),
                        size: 20,
                        color: texto,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          etiquetaCortaManiobra(luego),
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: TextStyle(
                            color: texto,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (nav.fueraDeRuta) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              nav.cargando
                  ? 'Recalculando desde tu posición…'
                  : 'Fuera de la ruta',
              style: TextStyle(
                color: texto,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      );
    }
    return Material(
      color: fondo,
      elevation: 6,
      borderRadius: BorderRadius.circular(20),
      child: Padding(padding: const EdgeInsets.all(12), child: cuerpo),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({
    required this.icono,
    required this.titulo,
    required this.color,
  });

  final IconData icono;
  final String titulo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icono, color: color, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            titulo,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

/// Alternativas (más rápida / más corta) al comenzar el tramo.
class PanelAlternativas extends StatelessWidget {
  const PanelAlternativas({
    super.key,
    required this.alternativas,
    required this.elegida,
    required this.onElegir,
  });

  final List<TramoNavegacion> alternativas;
  final TramoNavegacion? elegida;
  final ValueChanged<int> onElegir;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: <Widget>[
        for (var i = 0; i < alternativas.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
              child: Material(
                color: identical(alternativas[i], elegida)
                    ? scheme.primaryContainer
                    : scheme.surface,
                elevation: 4,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onElegir(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            alternativas[i].etiqueta,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${duracionLegible(alternativas[i].duracionS)} · '
                            '${distanciaLegible(alternativas[i].distanciaM)}',
                            style: const TextStyle(fontSize: 16),
                          ),
                          if (alternativas[i].incluyePeaje)
                            Text(
                              'Incluye peaje',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: scheme.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Tarjeta de llegada: no tapa el mapa ni se cierra sola.
class TarjetaLlegada extends StatelessWidget {
  const TarjetaLlegada({
    super.key,
    required this.parada,
    required this.hayMasParadas,
    required this.onRecolectada,
    required this.onAunNo,
  });

  final Parada parada;
  final bool hayMasParadas;
  final VoidCallback onRecolectada;
  final VoidCallback onAunNo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Llegaste: ${parada.nombre}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 56),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onPressed: onRecolectada,
                    child: Text(
                      hayMasParadas
                          ? 'Marcar recolectado e ir a la siguiente'
                          : 'Marcar recolectado',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(72, 56),
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: onAunNo,
                  child: const Text('Aún no'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra inferior compacta: tiempo · distancia · llegada en una fila y las
/// paradas restantes en una línea pequeña. Se expande para listar las paradas.
class BarraInferior extends StatefulWidget {
  const BarraInferior({
    super.key,
    required this.nav,
    required this.pendientes,
    required this.segundosTotales,
    required this.ahora,
    this.accion,
    this.menu,
  });

  final NavegacionState nav;
  final List<Parada> pendientes;
  final double segundosTotales;
  final DateTime ahora;

  /// Botón opcional (p. ej. "Marcar recolectado" tras posponer la llegada).
  final Widget? accion;

  /// Menú "⋯" con las acciones secundarias.
  final Widget? menu;

  @override
  State<BarraInferior> createState() => _BarraInferiorState();
}

class _BarraInferiorState extends State<BarraInferior> {
  bool _expandida = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final nav = widget.nav;
    final restantes = widget.pendientes.length;
    final tramo = nav.tramo;
    final restanteS = tramo?.restanteS(nav.progresoM);
    final restanteM = tramo?.restanteM(nav.progresoM);
    final llegada = restanteS == null || !restanteS.isFinite
        ? null
        : widget.ahora.add(Duration(seconds: restanteS.round()));
    final resumen = [
      restanteS == null ? '—' : duracionLegible(restanteS),
      restanteM == null ? '—' : distanciaLegible(restanteM),
      llegada == null ? '—' : horaCorta(llegada),
    ].join(' · ');
    final linea = restantes == 0
        ? 'Sin paradas pendientes'
        : '$restantes ${restantes == 1 ? 'parada restante' : 'paradas restantes'}'
              ' · ${duracionLegible(widget.segundosTotales)} en total';
    return Material(
      color: scheme.surface,
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _expandida = !_expandida),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            resumen,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            linea,
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _expandida ? 'Ocultar paradas' : 'Ver paradas',
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  onPressed: () => setState(() => _expandida = !_expandida),
                  icon: Icon(
                    _expandida
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                  ),
                ),
                ?widget.menu,
              ],
            ),
            if (widget.accion != null)
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Align(alignment: Alignment.center, child: widget.accion),
              ),
            if (tramo?.incluyePeaje ?? false)
              Row(
                children: <Widget>[
                  Icon(
                    Icons.toll_rounded,
                    size: 20,
                    color: eco.onPendienteContenedor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Incluye peaje',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: eco.onPendienteContenedor,
                    ),
                  ),
                ],
              ),
            if (_expandida)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 180),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(top: 4, right: 8),
                  children: <Widget>[
                    for (final Parada p in widget.pendientes)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          '${p.orden}. ${p.nombre}',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Texto que debe verse completo en [maxLineas] líneas: baja la fuente desde
/// [maximo] hasta [minimo] (nunca menos de 14 px); si aun así no cabe usa la
/// versión abreviada ([abreviarTexto]) y solo como último recurso recorta con
/// puntos suspensivos.
class TextoEnDosLineas extends StatelessWidget {
  const TextoEnDosLineas(
    this.texto, {
    super.key,
    required this.color,
    this.maximo = 18,
    this.minimo = 14,
    this.maxLineas = 2,
  });

  final String texto;
  final Color color;
  final double maximo;
  final double minimo;
  final int maxLineas;

  static bool _cabe(
    String texto,
    double tamano,
    double ancho,
    int maxLineas,
    TextScaler escala,
    TextDirection direccion,
  ) {
    final p = TextPainter(
      text: TextSpan(
        text: texto,
        style: TextStyle(
          fontSize: tamano,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
      textDirection: direccion,
      textScaler: escala,
      maxLines: maxLineas,
    )..layout(maxWidth: ancho);
    final r = !p.didExceedMaxLines;
    p.dispose();
    return r;
  }

  /// Mayor tamaño de fuente (entre [minimo] y [maximo]) con el que [texto]
  /// cabe en [maxLineas] líneas de [ancho] píxeles; [minimo] si no cabe.
  static double tamanoQueCabe({
    required String texto,
    required double ancho,
    required double maximo,
    required double minimo,
    required int maxLineas,
    required TextScaler escala,
    TextDirection direccion = TextDirection.ltr,
  }) {
    for (var t = maximo; t > minimo; t--) {
      if (_cabe(texto, t, ancho, maxLineas, escala, direccion)) {
        return t;
      }
    }
    return minimo;
  }

  @override
  Widget build(BuildContext context) {
    final escala = MediaQuery.textScalerOf(context);
    final direccion = Directionality.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        var mostrado = texto;
        var tamano = maximo;
        if (c.maxWidth.isFinite) {
          tamano = tamanoQueCabe(
            texto: texto,
            ancho: c.maxWidth,
            maximo: maximo,
            minimo: minimo,
            maxLineas: maxLineas,
            escala: escala,
            direccion: direccion,
          );
          if (tamano <= minimo &&
              !_cabe(texto, minimo, c.maxWidth, maxLineas, escala, direccion)) {
            mostrado = abreviarTexto(texto);
            tamano = tamanoQueCabe(
              texto: mostrado,
              ancho: c.maxWidth,
              maximo: maximo,
              minimo: minimo,
              maxLineas: maxLineas,
              escala: escala,
              direccion: direccion,
            );
          }
        }
        return Text(
          mostrado,
          maxLines: maxLineas,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: tamano,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        );
      },
    );
  }
}
