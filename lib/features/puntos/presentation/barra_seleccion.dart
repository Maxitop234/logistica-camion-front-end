import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../flota/application/seleccion_puntos_notifier.dart';
import '../application/puntos_notifiers.dart';
import '../data/puntos_repository.dart';
import '../domain/accion_masiva.dart';
import '../domain/punto_reciclaje.dart';
import '../domain/sector.dart';

/// Contador, atajos de selección y acciones sobre los puntos marcados.
class BarraSeleccion extends ConsumerStatefulWidget {
  const BarraSeleccion({
    super.key,
    required this.todos,
    required this.visibles,
    required this.sectores,
  });

  /// Todos los puntos cargados.
  final List<PuntoReciclaje> todos;

  /// Los que dibuja el mapa con los filtros de sector, nivel y ruta.
  final List<PuntoReciclaje> visibles;
  final List<Sector> sectores;

  @override
  ConsumerState<BarraSeleccion> createState() => _BarraSeleccionState();
}

class _BarraSeleccionState extends ConsumerState<BarraSeleccion> {
  bool _enviando = false;

  Future<void> _ejecutar(AccionMasiva accion, List<int> ids) async {
    final messenger = ScaffoldMessenger.of(context);
    Map<String, Object?> extra = const <String, Object?>{};
    if (accion == AccionMasiva.cambiarSector) {
      final sector = await _elegir<int>('Cambiar sector', <(int, String)>[
        for (final Sector s in widget.sectores) (s.id, s.etiqueta),
      ]);
      if (sector == null) {
        return;
      }
      extra = <String, Object?>{'sector_id': sector};
    } else if (accion == AccionMasiva.cambiarTipo) {
      final tipo = await _elegir<String>('Cambiar tipo', <(String, String)>[
        for (final TipoPunto t in TipoPunto.values) (t.name, t.etiqueta),
      ]);
      if (tipo == null) {
        return;
      }
      extra = <String, Object?>{'tipo_punto': tipo};
    }
    if (!mounted) {
      return;
    }

    setState(() => _enviando = true);
    final repo = ref.read(puntosRepositoryProvider);
    try {
      // La simulación dice qué se puede hacer antes de pedir confirmación.
      final previo = await repo.accionMasiva(
        accion,
        ids,
        extra: extra,
        simular: true,
      );
      if (!mounted) {
        return;
      }
      setState(() => _enviando = false);
      final confirmacion = await showEcoDialog<_Confirmacion>(
        context: context,
        builder: (BuildContext ctx) =>
            _ConfirmarDialog(accion: accion, previo: previo),
      );
      if (confirmacion == null || !mounted) {
        return;
      }
      setState(() => _enviando = true);
      final resultado = await repo.accionMasiva(
        accion,
        ids,
        extra: <String, Object?>{
          ...extra,
          if (confirmacion.desactivarConHistorial)
            'desactivar_con_historial': true,
        },
      );
      if (!mounted) {
        return;
      }
      setState(() => _enviando = false);
      ref.invalidate(puntosAdminProvider);
      ref.read(seleccionPuntosProvider.notifier).limpiar();
      await showEcoDialog<void>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: const Text('Resultado'),
          content: _Detalle(accion: accion, resultado: resultado),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message);
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  Future<T?> _elegir<T>(String titulo, List<(T, String)> opciones) =>
      showEcoDialog<T>(
        context: context,
        builder: (BuildContext ctx) => SimpleDialog(
          title: Text(titulo),
          children: <Widget>[
            for (final (T valor, String etiqueta) in opciones)
              SimpleDialogOption(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                onPressed: () => Navigator.of(ctx).pop(valor),
                child: Text(etiqueta),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final eco = context.eco;
    final seleccion = ref.watch(seleccionPuntosProvider);
    final notifier = ref.read(seleccionPuntosProvider.notifier);
    final ids = <int>[
      for (final PuntoReciclaje p in widget.todos)
        if (seleccion.ids.contains(p.id)) p.id,
    ];
    final visibles = <int>{
      for (final PuntoReciclaje p in widget.visibles) p.id,
    };
    final ocultos = ids.where((int id) => !visibles.contains(id)).length;
    final habilitada = ids.isNotEmpty && !_enviando;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: eco.infoContenedor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              '${ids.length} ${ids.length == 1 ? 'seleccionado' : 'seleccionados'}'
              '${ocultos > 0 ? ' ($ocultos fuera de los filtros)' : ''}',
              style: TextStyle(
                color: eco.onInfoContenedor,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Toca los puntos del mapa o marca las casillas de la lista.',
            style: TextStyle(color: eco.onInfoContenedor, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: visibles.isEmpty
                    ? null
                    : () => notifier.agregar(visibles),
                icon: const Icon(Icons.select_all_rounded),
                label: const Text('Seleccionar todos los visibles'),
              ),
              OutlinedButton.icon(
                onPressed: ids.isEmpty ? null : notifier.limpiar,
                icon: const Icon(Icons.deselect_rounded),
                label: const Text('Limpiar selección'),
              ),
              for (final (AccionMasiva accion, IconData icono)
                  in const <(AccionMasiva, IconData)>[
                    (AccionMasiva.desactivar, Icons.visibility_off_outlined),
                    (AccionMasiva.reactivar, Icons.restore_rounded),
                    (AccionMasiva.eliminar, Icons.delete_forever_outlined),
                    (AccionMasiva.cambiarSector, Icons.layers_outlined),
                    (AccionMasiva.cambiarTipo, Icons.apartment_rounded),
                  ])
                FilledButton.tonalIcon(
                  onPressed:
                      habilitada &&
                          (accion != AccionMasiva.cambiarSector ||
                              widget.sectores.isNotEmpty)
                      ? () => _ejecutar(accion, ids)
                      : null,
                  icon: Icon(icono),
                  label: Text(accion.etiqueta),
                ),
            ],
          ),
          if (_enviando) ...<Widget>[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}

class _Confirmacion {
  const _Confirmacion({this.desactivarConHistorial = false});

  final bool desactivarConHistorial;
}

class _ConfirmarDialog extends StatefulWidget {
  const _ConfirmarDialog({required this.accion, required this.previo});

  final AccionMasiva accion;
  final ResultadoMasivo previo;

  @override
  State<_ConfirmarDialog> createState() => _ConfirmarDialogState();
}

class _ConfirmarDialogState extends State<_ConfirmarDialog> {
  bool _desactivarResto = false;

  @override
  Widget build(BuildContext context) {
    final previo = widget.previo;
    final aplicar = previo.aplicados.length;
    final desactivables = widget.accion == AccionMasiva.eliminar
        ? previo.desactivables
        : 0;
    final total = aplicar + (_desactivarResto ? desactivables : 0);
    final texto = aplicar == 0 && _desactivarResto
        ? 'Desactivar $desactivables'
        : '${widget.accion.etiqueta} $aplicar';

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text('${widget.accion.etiqueta} puntos'),
      content: _Detalle(
        accion: widget.accion,
        resultado: previo,
        realizado: false,
        pie: desactivables == 0
            ? null
            : CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _desactivarResto,
                onChanged: (bool? v) =>
                    setState(() => _desactivarResto = v ?? false),
                title: Text(
                  desactivables == 1
                      ? 'Desactivar el que tiene historial'
                      : 'Desactivar los $desactivables que tienen historial',
                ),
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: total == 0
              ? null
              : () => Navigator.of(
                  context,
                ).pop(_Confirmacion(desactivarConHistorial: _desactivarResto)),
          child: Text(texto),
        ),
      ],
    );
  }
}

/// Resumen y, punto por punto, por qué se omiten.
class _Detalle extends StatelessWidget {
  const _Detalle({
    required this.accion,
    required this.resultado,
    this.realizado = true,
    this.pie,
  });

  final AccionMasiva accion;
  final ResultadoMasivo resultado;
  final bool realizado;
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              resumenMasivo(accion, resultado, realizado: realizado).join('\n'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (accion == AccionMasiva.eliminar && !realizado) ...<Widget>[
              const SizedBox(height: 8),
              const Text(
                'Solo se borran los puntos sin historial (rutas, lecturas, '
                'solicitudes o sensor). El borrado no se puede deshacer.',
              ),
            ],
            for (final PuntoOmitido o in resultado.omitidos.take(20))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${o.nombre}: ${o.motivo}',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (resultado.omitidos.length > 20)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('y ${resultado.omitidos.length - 20} más.'),
              ),
            ?pie,
          ],
        ),
      ),
    );
  }
}
