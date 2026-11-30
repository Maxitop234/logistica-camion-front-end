import 'package:flutter/material.dart';

import '../../../core/zoom/eco_overlays.dart';
import '../../camiones/domain/camion.dart';
import '../../choferes/domain/chofer.dart';
import '../domain/pareja_asignacion.dart';

/// Selector único de la pareja chofer-camión: un campo principal (por defecto
/// el chofer, intercambiable por el camión) y un segundo campo que se calcula
/// solo y queda bloqueado cuando la pareja ya existe.
class SelectorChoferCamion extends StatelessWidget {
  const SelectorChoferCamion({
    super.key,
    required this.modo,
    required this.pareja,
    required this.onModo,
    required this.onChofer,
    required this.onCamion,
  });

  final ModoSeleccion modo;
  final ParejaAsignacion pareja;
  final ValueChanged<ModoSeleccion> onModo;
  final ValueChanged<int?> onChofer;
  final ValueChanged<int?> onCamion;

  @override
  Widget build(BuildContext context) {
    final porChofer = modo == ModoSeleccion.chofer;
    final campoChofer = _CampoPareja<Chofer>(
      etiqueta: 'Chofer',
      icono: Icons.badge_outlined,
      vacio: !porChofer && pareja.camionId == null
          ? 'Elige primero un camión'
          : pareja.choferes.isEmpty
          ? 'No hay choferes disponibles'
          : 'Selecciona un chofer',
      opciones: pareja.choferes,
      ocupados: pareja.choferesOcupados,
      elegidoId: pareja.choferId,
      idDe: (Chofer c) => c.id,
      titulo: (Chofer c) => c.nombre,
      detalle: (Chofer c) => c.camionPatente == null
          ? 'Disponible · sin camión asignado'
          : 'Disponible · camión ${c.camionPatente}',
      bloqueado: !porChofer && pareja.bloqueado,
      onElegir: onChofer,
    );
    final campoCamion = _CampoPareja<Camion>(
      etiqueta: 'Camión',
      icono: Icons.local_shipping_outlined,
      vacio: porChofer && pareja.choferId == null
          ? 'Elige primero un chofer'
          : pareja.camiones.isEmpty
          ? 'No hay camiones disponibles'
          : 'Selecciona un camión',
      opciones: pareja.camiones,
      ocupados: pareja.camionesOcupados,
      elegidoId: pareja.camionId,
      idDe: (Camion c) => c.id,
      titulo: (Camion c) => '${c.patente} · ${c.marca} ${c.modelo}',
      detalle: (Camion c) => c.choferNombre == null
          ? 'Disponible · sin chofer asignado'
          : 'Disponible · chofer ${c.choferNombre}',
      bloqueado: porChofer && pareja.bloqueado,
      onElegir: onCamion,
    );
    // El campo principal va primero; el otro se completa o filtra solo.
    final campos = porChofer
        ? <Widget>[campoChofer, campoCamion]
        : <Widget>[campoCamion, campoChofer];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SegmentedButton<ModoSeleccion>(
          showSelectedIcon: false,
          segments: const <ButtonSegment<ModoSeleccion>>[
            ButtonSegment<ModoSeleccion>(
              value: ModoSeleccion.chofer,
              icon: Icon(Icons.badge_outlined),
              label: Text('Elegir por chofer'),
            ),
            ButtonSegment<ModoSeleccion>(
              value: ModoSeleccion.camion,
              icon: Icon(Icons.local_shipping_outlined),
              label: Text('Elegir por camión'),
            ),
          ],
          selected: <ModoSeleccion>{modo},
          onSelectionChanged: (Set<ModoSeleccion> s) => onModo(s.first),
        ),
        const SizedBox(height: 14),
        campos.first,
        const SizedBox(height: 12),
        campos.last,
      ],
    );
  }
}

/// Campo con el aspecto de un campo de texto que abre una lista de opciones
/// con tarjeta; si está [bloqueado] se ve (con candado) pero no se toca. Los
/// [ocupados] se listan deshabilitados con su motivo.
class _CampoPareja<T> extends StatelessWidget {
  const _CampoPareja({
    required this.etiqueta,
    required this.icono,
    required this.vacio,
    required this.opciones,
    required this.ocupados,
    required this.elegidoId,
    required this.idDe,
    required this.titulo,
    required this.detalle,
    required this.bloqueado,
    required this.onElegir,
  });

  final String etiqueta;
  final IconData icono;
  final String vacio;
  final List<T> opciones;
  final List<(T, String)> ocupados;
  final int? elegidoId;
  final int Function(T) idDe;
  final String Function(T) titulo;
  final String Function(T) detalle;
  final bool bloqueado;
  final ValueChanged<int?> onElegir;

  T? get _elegido => opciones.where((T o) => idDe(o) == elegidoId).firstOrNull;

  Future<void> _abrir(BuildContext context) async {
    final id = await showEcoDialog<int>(
      context: context,
      builder: (BuildContext ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return SimpleDialog(
          title: Text(etiqueta),
          children: <Widget>[
            for (final T o in opciones)
              ListTile(
                minVerticalPadding: 10,
                leading: CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  child: Icon(icono),
                ),
                title: Text(
                  titulo(o),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(detalle(o)),
                selected: idDe(o) == elegidoId,
                trailing: idDe(o) == elegidoId
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(ctx).pop(idDe(o)),
              ),
            for (final (T o, String motivo) in ocupados)
              ListTile(
                enabled: false,
                minVerticalPadding: 10,
                leading: CircleAvatar(
                  backgroundColor: scheme.surfaceContainerHighest,
                  foregroundColor: scheme.onSurfaceVariant,
                  child: const Icon(Icons.block_rounded),
                ),
                title: Text(titulo(o)),
                subtitle: Text(motivo),
              ),
          ],
        );
      },
    );
    if (id != null) {
      onElegir(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final elegido = _elegido;
    final habilitado =
        !bloqueado && (opciones.isNotEmpty || ocupados.isNotEmpty);
    final contenido = InputDecorator(
      decoration: InputDecoration(
        labelText: bloqueado
            ? '$etiqueta (asignado automáticamente)'
            : etiqueta,
        prefixIcon: Icon(icono),
        suffixIcon: Icon(
          bloqueado
              ? Icons.lock_outline_rounded
              : Icons.arrow_drop_down_rounded,
        ),
        filled: bloqueado,
        fillColor: bloqueado ? scheme.surfaceContainerHighest : null,
      ),
      child: elegido == null
          ? Text(vacio, style: TextStyle(color: scheme.onSurfaceVariant))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  titulo(elegido),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Text(
                  detalle(elegido),
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
    return Semantics(
      button: habilitado,
      label: etiqueta,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: habilitado ? () => _abrir(context) : null,
        child: contenido,
      ),
    );
  }
}
