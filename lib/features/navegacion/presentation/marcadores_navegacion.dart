import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../rutas/domain/ruta_activa.dart';

/// Marcador de una parada: número, la siguiente más grande y en rojo, y una
/// marca de verificación cuando ya fue recolectada. Se usa igual en la
/// navegación a pantalla completa y en el mapa de "Mi ruta".
Marker marcadorParadaNavegacion(
  BuildContext context,
  Parada p,
  bool destacada, {
  VoidCallback? onTap,
}) {
  final scheme = Theme.of(context).colorScheme;
  final lado = destacada ? 44.0 : 32.0;
  final circulo = DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: p.recolectada
          ? scheme.surfaceContainerHighest
          : (destacada ? scheme.error : scheme.secondary),
      border: Border.all(color: scheme.surface, width: 3),
    ),
    child: Center(
      child: p.recolectada
          ? Icon(Icons.check_rounded, size: 18, color: scheme.onSurface)
          : Text(
              '${p.orden}',
              style: TextStyle(
                color: destacada ? scheme.onError : scheme.onSecondary,
                fontWeight: FontWeight.w900,
                fontSize: destacada ? 20 : 15,
              ),
            ),
    ),
  );
  return Marker(
    point: LatLng(p.ubicacion.latitud, p.ubicacion.longitud),
    width: lado,
    height: lado,
    child: Semantics(
      button: onTap != null,
      label: 'Parada ${p.orden}: ${p.nombre}',
      child: onTap == null
          ? circulo
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: circulo,
            ),
    ),
  );
}

/// Marcador del camión: flecha que apunta según el [rumbo]; con [rotado] el
/// mapa ya gira con el rumbo y la flecha apunta hacia arriba.
Marker marcadorCamionNavegacion(
  GeoPunto pos,
  double rumbo, {
  required bool rotado,
}) => Marker(
  point: LatLng(pos.latitud, pos.longitud),
  width: 52,
  height: 52,
  child: _MarcadorCamion(rumbo: rumbo, rotado: rotado),
);

/// Marcador del ingreso a pie: solo un ícono; el texto aparece al tocarlo y
/// así nunca se sale del borde de la pantalla.
Marker marcadorAccesoAPie(GeoPunto calle) => Marker(
  point: LatLng(calle.latitud, calle.longitud),
  width: 48,
  height: 48,
  child: const _EtiquetaAcceso(),
);

class _MarcadorCamion extends StatelessWidget {
  const _MarcadorCamion({required this.rumbo, required this.rotado});

  final double rumbo;
  final bool rotado;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Tu camión',
      child: Transform.rotate(
        angle: rotado ? 0 : rumbo * 3.141592653589793 / 180,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary,
            border: Border.all(color: scheme.onPrimary, width: 4),
            boxShadow: const <BoxShadow>[
              BoxShadow(blurRadius: 8, color: Color(0x66000000)),
            ],
          ),
          child: Icon(
            Icons.navigation_rounded,
            color: scheme.onPrimary,
            size: 30,
          ),
        ),
      ),
    );
  }
}

class _EtiquetaAcceso extends StatelessWidget {
  const _EtiquetaAcceso();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Acceso a pie / ingreso',
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      textStyle: TextStyle(
        color: scheme.onTertiaryContainer,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.tertiary, width: 2),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.tertiaryContainer,
          border: Border.all(color: scheme.tertiary, width: 2),
        ),
        child: Icon(
          Icons.directions_walk_rounded,
          color: scheme.onTertiaryContainer,
        ),
      ),
    );
  }
}
