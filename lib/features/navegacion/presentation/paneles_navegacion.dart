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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: texto.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(iconoMaterial(icono), size: 44, color: texto),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      distanciaLegible(distancia),
                      style: TextStyle(
                        color: texto,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                    Text(
                      instruccion,
                      style: TextStyle(
                        color: texto,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (luego != null) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Icon(
                  iconoMaterial(iconoDeManiobra(luego.tipo, luego.modificador)),
                  size: 22,
                  color: texto.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Luego: ${textoManiobra(luego)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: texto.withValues(alpha: 0.9),
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (nav.fueraDeRuta) ...<Widget>[
            const SizedBox(height: 8),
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
      child: Padding(padding: const EdgeInsets.all(14), child: cuerpo),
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

/// Barra inferior: tiempo y distancia a la próxima parada, hora de llegada y
/// paradas restantes con su tiempo total.
class BarraInferior extends StatelessWidget {
  const BarraInferior({
    super.key,
    required this.nav,
    required this.paradasRestantes,
    required this.segundosTotales,
    required this.ahora,
    this.accion,
  });

  final NavegacionState nav;
  final int paradasRestantes;
  final double segundosTotales;
  final DateTime ahora;

  /// Botón opcional (p. ej. "Marcar recolectado" tras posponer la llegada).
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final tramo = nav.tramo;
    final restanteS = tramo?.restanteS(nav.progresoM);
    final restanteM = tramo?.restanteM(nav.progresoM);
    final llegada = restanteS == null
        ? null
        : ahora.add(Duration(seconds: restanteS.round()));
    return Material(
      color: scheme.surface,
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _Dato(
                    etiqueta: 'A la parada',
                    valor: restanteS == null ? '—' : duracionLegible(restanteS),
                  ),
                ),
                Expanded(
                  child: _Dato(
                    etiqueta: 'Distancia',
                    valor: restanteM == null
                        ? '—'
                        : distanciaLegible(restanteM),
                  ),
                ),
                Expanded(
                  child: _Dato(
                    etiqueta: 'Llegada',
                    valor: llegada == null ? '—' : horaCorta(llegada),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    paradasRestantes == 0
                        ? 'Sin paradas pendientes'
                        : '$paradasRestantes '
                              '${paradasRestantes == 1 ? 'parada restante' : 'paradas restantes'}'
                              ' · ${duracionLegible(segundosTotales)} en total',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ?accion,
              ],
            ),
            if (tramo?.incluyePeaje ?? false) ...<Widget>[
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Icon(Icons.toll_rounded, color: eco.onPendienteContenedor),
                  const SizedBox(width: 6),
                  Text(
                    'Incluye peaje',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: eco.onPendienteContenedor,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          valor,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        Text(
          etiqueta,
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
