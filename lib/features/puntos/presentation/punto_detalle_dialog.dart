import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/eco_colors.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../licencia/domain/licencia_chofer.dart';
import '../../rutas/domain/estado_llenado.dart';
import '../application/puntos_notifiers.dart';
import '../data/puntos_repository.dart';
import '../domain/punto_reciclaje.dart';
import 'punto_form_dialog.dart';

/// Abre el panel de detalle de un punto de reciclaje (modo completo para el
/// administrador o lectura limpia para el chofer).
Future<void> showPuntoDetalleDialog(
  BuildContext context, {
  required PuntoReciclaje punto,
  required bool esAdmin,
}) => showEcoDialog<void>(
  context: context,
  builder: (BuildContext ctx) =>
      _PuntoDetalleDialog(puntoInicial: punto, esAdmin: esAdmin),
);

class _PuntoDetalleDialog extends ConsumerStatefulWidget {
  const _PuntoDetalleDialog({
    required this.puntoInicial,
    required this.esAdmin,
  });

  final PuntoReciclaje puntoInicial;
  final bool esAdmin;

  @override
  ConsumerState<_PuntoDetalleDialog> createState() =>
      _PuntoDetalleDialogState();
}

class _PuntoDetalleDialogState extends ConsumerState<_PuntoDetalleDialog> {
  late PuntoReciclaje _punto;
  bool _cargandoDetalle = false;
  bool _procesando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _punto = widget.puntoInicial;
    if (widget.esAdmin) {
      _cargarDetalle();
    }
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _cargandoDetalle = true;
      _error = null;
    });
    try {
      final detalle = await ref
          .read(puntosRepositoryProvider)
          .detalle(_punto.id);
      if (mounted) {
        setState(() {
          _punto = detalle;
          _cargandoDetalle = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _cargandoDetalle = false;
        });
      }
    }
  }

  Future<void> _editar() async {
    final actualizado = await showPuntoFormDialog(context, punto: _punto);
    if (actualizado != null && mounted) {
      setState(() => _punto = actualizado);
    }
  }

  Future<void> _ajustarNivelManual() async {
    final nuevoNivel = await showEcoDialog<int>(
      context: context,
      builder: (BuildContext ctx) =>
          _AjustarNivelDialog(nivelInicial: _punto.porcentajeLlenado),
    );
    if (nuevoNivel == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      final actualizado = await ref
          .read(puntosAdminProvider.notifier)
          .actualizar(_punto.id, <String, Object?>{
            'porcentaje_llenado': nuevoNivel,
          });
      if (mounted) {
        setState(() {
          _punto = actualizado;
          _procesando = false;
        });
        showEcoSnackBar(
          messenger,
          'Nivel actualizado manualmente a $nuevoNivel %.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _procesando = false;
        });
      }
    }
  }

  Future<void> _simularLecturaIot() async {
    final payload = await showEcoDialog<Map<String, Object?>>(
      context: context,
      builder: (BuildContext ctx) => _SimularLecturaIotDialog(
        alturaContenedorCm: _punto.alturaContenedorCm,
      ),
    );
    if (payload == null || !mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      final actualizado = await ref
          .read(puntosRepositoryProvider)
          .simularLecturaIot(_punto.id, payload);
      ref.invalidate(puntosAdminProvider);
      if (mounted) {
        setState(() {
          _punto = actualizado;
          _procesando = false;
        });
        showEcoSnackBar(
          messenger,
          'Lectura IoT simulada: ${actualizado.porcentajeLlenado} % '
          '(${actualizado.estadoLlenado.etiqueta}).',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _procesando = false;
        });
      }
    }
  }

  Future<void> _generarTokenSensor() async {
    final confirmar = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: Text(
          _punto.tieneSensor ? 'Rotar token del sensor' : 'Generar token IoT',
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            _punto.tieneSensor
                ? 'Se generará un nuevo token para ${_punto.nombre} y el token '
                      'anterior dejará de funcionar de inmediato. El nuevo token '
                      'se mostrará una sola vez.'
                : 'Se generará un token exclusivo para autenticar el ESP32 de '
                      '${_punto.nombre} en /api/v1/iot/lecturas. Se mostrará una '
                      'sola vez.',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(_punto.tieneSensor ? 'Rotar token' : 'Generar token'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) {
      return;
    }

    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      final resultado = await ref
          .read(puntosRepositoryProvider)
          .generarTokenSensor(_punto.id);
      ref.invalidate(puntosAdminProvider);
      if (!mounted) {
        return;
      }
      setState(() {
        _punto = resultado.punto;
        _procesando = false;
      });
      await showEcoDialog<void>(
        context: context,
        builder: (BuildContext ctx) =>
            _TokenSensorGeneradoDialog(datos: resultado),
      );
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _procesando = false;
        });
      }
    }
  }

  Future<void> _alternarActivo() async {
    final desactivar = _punto.activo;
    final confirmar = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: Text(desactivar ? 'Desactivar punto' : 'Reactivar punto'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            desactivar
                ? '¿Desactivar «${_punto.nombre}»? Dejará de considerarse en '
                      'las rutas generadas y dejará de aceptar lecturas IoT.'
                : '¿Reactivar «${_punto.nombre}» para incluirlo nuevamente en '
                      'la operación?',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(desactivar ? 'Desactivar' : 'Reactivar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      if (desactivar) {
        await ref.read(puntosAdminProvider.notifier).desactivar(_punto.id);
      } else {
        await ref.read(puntosAdminProvider.notifier).reactivar(_punto.id);
      }
      if (mounted) {
        setState(() {
          _punto = PuntoReciclaje(
            id: _punto.id,
            nombre: _punto.nombre,
            direccion: _punto.direccion,
            tipoPunto: _punto.tipoPunto,
            posicion: _punto.posicion,
            porcentajeLlenado: _punto.porcentajeLlenado,
            estadoLlenado: _punto.estadoLlenado,
            origenActualizacion: _punto.origenActualizacion,
            ultimaActualizacion: _punto.ultimaActualizacion,
            alturaContenedorCm: _punto.alturaContenedorCm,
            tieneSensor: _punto.tieneSensor,
            sensorCodigo: _punto.sensorCodigo,
            bateriaVoltaje: _punto.bateriaVoltaje,
            ultimoHeartbeatIot: _punto.ultimoHeartbeatIot,
            activo: !desactivar,
            lecturas: _punto.lecturas,
          );
          _procesando = false;
        });
        showEcoSnackBar(
          messenger,
          desactivar
              ? 'Punto «${_punto.nombre}» desactivado.'
              : 'Punto «${_punto.nombre}» reactivado.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _procesando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final colores = coloresLlenado(context, _punto.estadoLlenado);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _punto.nombre,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: <Widget>[
                            _EtiquetaChip(
                              texto: _punto.tipoPunto.etiqueta,
                              fondo: scheme.secondaryContainer,
                              fg: scheme.onSecondaryContainer,
                              icono: _punto.tipoPunto == TipoPunto.condominio
                                  ? Icons.apartment_rounded
                                  : Icons.location_city_rounded,
                            ),
                            _EtiquetaChip(
                              texto: _punto.activo ? 'Activo' : 'Inactivo',
                              fondo: _punto.activo
                                  ? eco.exitoContenedor
                                  : scheme.errorContainer,
                              fg: _punto.activo
                                  ? eco.onExitoContenedor
                                  : scheme.onErrorContainer,
                              icono: _punto.activo
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.pause_circle_outline_rounded,
                            ),
                            _EtiquetaChip(
                              texto: _punto.tieneSensor
                                  ? 'Sensor ${_punto.sensorCodigo ?? 'IoT'}'
                                  : 'Modo manual',
                              fondo: _punto.tieneSensor
                                  ? eco.infoContenedor
                                  : eco.neutroContenedor,
                              fg: _punto.tieneSensor
                                  ? eco.onInfoContenedor
                                  : eco.onNeutroContenedor,
                              icono: _punto.tieneSensor
                                  ? Icons.sensors_rounded
                                  : Icons.touch_app_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Dirección y coordenadas.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.place_outlined, color: scheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                _punto.direccion,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Coordenadas: '
                                '${_punto.posicion.latitud.toStringAsFixed(5)}, '
                                '${_punto.posicion.longitud.toStringAsFixed(5)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Estado de llenado y calibración.
                    EcoCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              const Text(
                                'Nivel de llenado',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              EstadoLlenadoBadge(
                                estado: _punto.estadoLlenado,
                                sufijo: '· ${_punto.porcentajeLlenado} %',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _punto.porcentajeLlenado / 100,
                              minHeight: 10,
                              color: colores.borde,
                              backgroundColor: scheme.surfaceContainerHighest,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Origen: ${etiquetaOrigenLectura(_punto.origenActualizacion)}'
                            '${_punto.ultimaActualizacion != null ? ' · ${fechaHoraLocal(_punto.ultimaActualizacion!)}' : ''}',
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Altura calibrada: ${_punto.alturaContenedorCm.toStringAsFixed(0)} cm'
                            '${_punto.bateriaVoltaje != null ? ' · Batería ${_punto.bateriaVoltaje!.toStringAsFixed(2)} V' : ''}'
                            '${_punto.ultimoHeartbeatIot != null ? ' · Último IoT ${fechaHoraLocal(_punto.ultimoHeartbeatIot!)}' : ''}',
                            style: TextStyle(
                              fontSize: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.esAdmin) ...<Widget>[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilledButton.tonalIcon(
                            onPressed: _procesando ? null : _editar,
                            icon: const Icon(Icons.edit_location_alt_outlined),
                            label: const Text('Editar punto'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _ajustarNivelManual,
                            icon: const Icon(Icons.tune_rounded),
                            label: const Text('Ajustar nivel'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _simularLecturaIot,
                            icon: const Icon(Icons.sensors_rounded),
                            label: const Text('Simular lectura IoT'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _generarTokenSensor,
                            icon: const Icon(Icons.key_rounded),
                            label: Text(
                              _punto.tieneSensor
                                  ? 'Rotar token IoT'
                                  : 'Generar token IoT',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _alternarActivo,
                            icon: Icon(
                              _punto.activo
                                  ? Icons.block_rounded
                                  : Icons.restart_alt_rounded,
                            ),
                            label: Text(
                              _punto.activo ? 'Desactivar' : 'Reactivar',
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: TextStyle(fontSize: 14, color: scheme.error),
                      ),
                    ],
                    if (widget.esAdmin) ...<Widget>[
                      const SizedBox(height: 18),
                      Text(
                        'Últimas mediciones',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      if (_cargandoDetalle)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_punto.lecturas.isEmpty)
                        Text(
                          'Aún no hay mediciones registradas para este punto.',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else
                        Column(
                          children: <Widget>[
                            for (final LecturaPunto l in _punto.lecturas)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: EcoCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      EstadoLlenadoBadge(
                                        estado: l.estadoLlenado,
                                        sufijo: '· ${l.porcentajeLlenado} %',
                                      ),
                                      Text(
                                        etiquetaOrigenLectura(l.origen),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (l.distanciaCm != null)
                                        Text(
                                          '${l.distanciaCm!.toStringAsFixed(1)} cm',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      if (l.bateriaVoltaje != null)
                                        Text(
                                          '${l.bateriaVoltaje!.toStringAsFixed(2)} V',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      if (l.medidoEn != null)
                                        Text(
                                          fechaHoraLocal(l.medidoEn!),
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EtiquetaChip extends StatelessWidget {
  const _EtiquetaChip({
    required this.texto,
    required this.fondo,
    required this.fg,
    required this.icono,
  });

  final String texto;
  final Color fondo;
  final Color fg;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _AjustarNivelDialog extends StatefulWidget {
  const _AjustarNivelDialog({required this.nivelInicial});

  final int nivelInicial;

  @override
  State<_AjustarNivelDialog> createState() => _AjustarNivelDialogState();
}

class _AjustarNivelDialogState extends State<_AjustarNivelDialog> {
  late double _valor;

  @override
  void initState() {
    super.initState();
    _valor = widget.nivelInicial.clamp(0, 100).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final entero = _valor.round();
    final estado = EstadoLlenado.fromPorcentaje(entero);
    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Ajustar nivel manual'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            EstadoLlenadoBadge(estado: estado, sufijo: '· $entero %'),
            const SizedBox(height: 12),
            Slider(
              value: _valor,
              min: 0,
              max: 100,
              divisions: 100,
              label: '$entero %',
              onChanged: (double v) => setState(() => _valor = v),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(entero),
          child: const Text('Guardar nivel'),
        ),
      ],
    );
  }
}

class _SimularLecturaIotDialog extends StatefulWidget {
  const _SimularLecturaIotDialog({required this.alturaContenedorCm});

  final double alturaContenedorCm;

  @override
  State<_SimularLecturaIotDialog> createState() =>
      _SimularLecturaIotDialogState();
}

class _SimularLecturaIotDialogState extends State<_SimularLecturaIotDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _distancia = TextEditingController(text: '24');
  final TextEditingController _porcentaje = TextEditingController(text: '80');
  final TextEditingController _voltaje = TextEditingController(text: '3.90');
  bool _usarDistancia = true;

  @override
  void dispose() {
    _distancia.dispose();
    _porcentaje.dispose();
    _voltaje.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final distanciaVal = double.tryParse(
      _distancia.text.trim().replaceAll(',', '.'),
    );
    final estimado = _usarDistancia && distanciaVal != null
        ? EstadoLlenado.porcentajeDesdeDistancia(
            distanciaCm: distanciaVal,
            alturaContenedorCm: widget.alturaContenedorCm,
          )
        : (int.tryParse(_porcentaje.text.trim()) ?? 0).clamp(0, 100);

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Simular lectura IoT'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: <Widget>[
                Text(
                  'Prueba la fórmula real del sensor ESP32 (altura calibrada '
                  '${widget.alturaContenedorCm.toStringAsFixed(0)} cm).',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    minimumSize: WidgetStatePropertyAll<Size>(Size(48, 48)),
                  ),
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('Distancia (cm)'),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('Porcentaje (%)'),
                    ),
                  ],
                  selected: <bool>{_usarDistancia},
                  onSelectionChanged: (Set<bool> s) =>
                      setState(() => _usarDistancia = s.first),
                ),
                if (_usarDistancia)
                  TextFormField(
                    controller: _distancia,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Distancia medida (cm)',
                      hintText: 'Ej. 24',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (String? v) {
                      final n = double.tryParse(
                        (v ?? '').trim().replaceAll(',', '.'),
                      );
                      return (n == null || n < 0 || n > 500)
                          ? 'Ingresa un valor entre 0 y 500 cm'
                          : null;
                    },
                  )
                else
                  TextFormField(
                    controller: _porcentaje,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Porcentaje de llenado (%)',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (String? v) {
                      final n = int.tryParse((v ?? '').trim());
                      return (n == null || n < 0 || n > 100)
                          ? 'Ingresa un valor entre 0 y 100'
                          : null;
                    },
                  ),
                TextFormField(
                  controller: _voltaje,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Batería (V, opcional)',
                    hintText: 'Ej. 3.90',
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    const Text(
                      'Resultado estimado:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    EstadoLlenadoBadge(
                      estado: EstadoLlenado.fromPorcentaje(estimado),
                      sufijo: '· $estimado %',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) {
              return;
            }
            final voltaje = double.tryParse(
              _voltaje.text.trim().replaceAll(',', '.'),
            );
            final body = <String, Object?>{
              if (_usarDistancia)
                'distancia_cm': double.parse(
                  _distancia.text.trim().replaceAll(',', '.'),
                )
              else
                'porcentaje_llenado': int.parse(_porcentaje.text.trim()),
              'bateria_voltaje': ?voltaje,
            };
            Navigator.of(context).pop(body);
          },
          child: const Text('Enviar simulación'),
        ),
      ],
    );
  }
}

class _TokenSensorGeneradoDialog extends StatelessWidget {
  const _TokenSensorGeneradoDialog({required this.datos});

  final TokenSensorGenerado datos;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final eco = context.eco;
    final endpointCompleto = '${AppConfig.apiBaseUrl}${datos.endpointIot}';
    final ejemploJson = const JsonEncoder.withIndent('  ')
        .convert(datos.ejemploPayload);

    return AlertDialog(
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: const Text('Token del sensor ESP32'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: <Widget>[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: eco.pendienteContenedor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Copia y guarda este token ahora: por seguridad no volverá a '
                  'mostrarse en texto plano.',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: eco.onPendienteContenedor,
                  ),
                ),
              ),
              Text(
                'Sensor: ${datos.sensorCodigo}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  datos.token,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: datos.token));
                  showEcoSnackBar(
                    ScaffoldMessenger.of(context),
                    'Token copiado al portapapeles.',
                    zoom: EcoZoomScope.of(context),
                  );
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copiar token'),
              ),
              const Text(
                'Configuración para firmware ESP32',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              Text(
                'POST $endpointCompleto\nAuthorization: Bearer <TOKEN>',
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SelectableText(
                  ejemploJson,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Entendido'),
        ),
      ],
    );
  }
}
