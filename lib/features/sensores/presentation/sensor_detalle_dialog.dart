import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/format/formatos.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../puntos/application/puntos_notifiers.dart';
import '../../puntos/domain/punto_reciclaje.dart';
import '../application/dispositivos_notifiers.dart';
import '../domain/dispositivo.dart';
import 'estado_sensor_chip.dart';

Future<void> showSensorDetalleDialog(BuildContext context, int id) =>
    showEcoDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _SensorDetalleDialog(id: id),
    );

class _SensorDetalleDialog extends ConsumerStatefulWidget {
  const _SensorDetalleDialog({required this.id});

  final int id;

  @override
  ConsumerState<_SensorDetalleDialog> createState() =>
      _SensorDetalleDialogState();
}

class _SensorDetalleDialogState extends ConsumerState<_SensorDetalleDialog> {
  bool _procesando = false;
  String? _error;

  /// Ejecuta una acción del sensor mostrando el error del servidor, si hay.
  Future<void> _ejecutar(
    Future<void> Function() accion, {
    String? exito,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() {
      _procesando = true;
      _error = null;
    });
    try {
      await accion();
      if (exito != null) {
        showEcoSnackBar(messenger, exito, zoom: zoom);
      }
    } on ApiException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) {
        setState(() => _procesando = false);
      }
    }
  }

  Future<bool> _confirmar({
    required String titulo,
    required String mensaje,
    required String boton,
    bool peligro = false,
  }) async {
    final r = await showEcoDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        title: Text(titulo),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(mensaje),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: peligro
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                    foregroundColor: Theme.of(ctx).colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(boton),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  Future<void> _calibrar(Dispositivo d) async {
    final ok = await _confirmar(
      titulo: 'Calibrar vacío',
      mensaje:
          'Se usará la última lectura (${d.ultimaDistanciaCm?.toStringAsFixed(1)} cm) '
          'como contenedor vacío (0 %). Hazlo solo con el contenedor vacío.',
      boton: 'Calibrar',
    );
    if (ok) {
      await _ejecutar(
        ref.read(dispositivoDetalleProvider(widget.id).notifier).calibrarVacio,
        exito: 'Calibración guardada: la altura del contenedor se ajustó.',
      );
    }
  }

  Future<void> _accion(
    Dispositivo d, {
    required String accion,
    required String titulo,
    required String mensaje,
    required String boton,
    required String exito,
    bool peligro = false,
  }) async {
    final ok = await _confirmar(
      titulo: titulo,
      mensaje: mensaje,
      boton: boton,
      peligro: peligro,
    );
    if (ok) {
      await _ejecutar(
        () => ref
            .read(dispositivoDetalleProvider(widget.id).notifier)
            .ejecutar(accion),
        exito: exito,
      );
    }
  }

  /// Motivo si el punto del sensor está en una ruta.
  String? _bloqueo(Dispositivo d) => ref
      .watch(puntosAdminProvider)
      .value
      ?.where((PuntoReciclaje p) => p.id == d.punto?.id)
      .firstOrNull
      ?.enRuta
      ?.bloqueo;

  Future<void> _mover(Dispositivo d) async {
    final puntos =
        ref.read(puntosAdminProvider).value ?? const <PuntoReciclaje>[];
    final libres = puntos
        .where(
          (PuntoReciclaje p) => p.activo && !p.tieneSensor && p.enRuta == null,
        )
        .toList();
    final elegido = await showEcoDialog<int>(
      context: context,
      builder: (BuildContext ctx) => _ElegirPuntoDialog(puntos: libres),
    );
    if (elegido == null || !mounted) {
      return;
    }
    final nombre = libres
        .firstWhere((PuntoReciclaje p) => p.id == elegido)
        .nombre;
    final ok = await _confirmar(
      titulo: 'Mover sensor',
      mensaje:
          '¿Mover ${d.codigoHardware} a «$nombre»? Dejará de medir '
          '${d.punto?.nombre ?? 'su punto actual'}.',
      boton: 'Mover',
    );
    if (ok) {
      await _ejecutar(
        () => ref
            .read(dispositivoDetalleProvider(widget.id).notifier)
            .mover(elegido),
        exito: 'Sensor movido a $nombre.',
      );
      ref.invalidate(puntosAdminProvider);
    }
  }

  Future<void> _editar(Dispositivo d) async {
    final datos = await showEcoDialog<Map<String, Object?>>(
      context: context,
      builder: (BuildContext ctx) => _EditarCalibracionDialog(sensor: d),
    );
    if (datos != null && mounted) {
      await _ejecutar(
        () => ref
            .read(dispositivoDetalleProvider(widget.id).notifier)
            .actualizar(datos),
        exito: 'Calibración actualizada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalle = ref.watch(dispositivoDetalleProvider(widget.id));
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
        child: detalle.when(
          loading: () => const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (Object e, StackTrace _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              e is ApiException ? e.message : 'No se pudo cargar el sensor.',
              style: TextStyle(color: scheme.error),
            ),
          ),
          data: (Dispositivo d) => SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        d.codigoHardware,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    EstadoSensorChip(estado: d.estadoConexion),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  d.punto == null
                      ? 'Sin punto asignado'
                      : '${d.punto!.nombre}${d.punto!.direccion == null ? '' : ' · ${d.punto!.direccion}'}',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _EnVivo(sensor: d),
                if (d.lecturasInvalidasSeguidas >= 3) ...<Widget>[
                  const SizedBox(height: 10),
                  _Aviso(
                    '${d.lecturasInvalidasSeguidas} lecturas inválidas seguidas: '
                    'revisa la orientación del sensor, obstáculos o humedad.',
                  ),
                ],
                const SizedBox(height: 16),
                _Calibracion(
                  sensor: d,
                  procesando: _procesando,
                  onCalibrar: () => _calibrar(d),
                  onEditar: () => _editar(d),
                ),
                const SizedBox(height: 16),
                _Historial(lecturas: d.lecturas),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (d.esActivo) ...<Widget>[
                      if (_bloqueo(d) case final String motivo?)
                        Text('$motivo: no se puede mover ni desvincular.'),
                      OutlinedButton.icon(
                        onPressed: _procesando || _bloqueo(d) != null
                            ? null
                            : () => _mover(d),
                        icon: const Icon(Icons.drive_file_move_outlined),
                        label: const Text('Mover'),
                      ),
                      if (d.punto != null)
                        OutlinedButton.icon(
                          onPressed: _procesando || _bloqueo(d) != null
                              ? null
                              : () => _accion(
                                  d,
                                  accion: 'desvincular',
                                  titulo: 'Desvincular sensor',
                                  mensaje:
                                      '${d.codigoHardware} dejará de medir '
                                      '«${d.punto!.nombre}» y sus lecturas se '
                                      'rechazarán hasta asignarlo a otro punto.',
                                  boton: 'Desvincular',
                                  exito: 'Sensor desvinculado.',
                                ),
                          icon: const Icon(Icons.link_off_rounded),
                          label: const Text('Desvincular'),
                        ),
                      OutlinedButton.icon(
                        onPressed: _procesando
                            ? null
                            : () => _accion(
                                d,
                                accion: 'rotar-token',
                                titulo: 'Rotar token',
                                mensaje:
                                    'El token actual dejará de funcionar de '
                                    'inmediato. El sensor retirará uno nuevo '
                                    'solo, sin que tengas que copiarlo.',
                                boton: 'Rotar token',
                                exito: 'Token rotado. El sensor retirará el nuevo.',
                              ),
                        icon: const Icon(Icons.key_rounded),
                        label: const Text('Rotar token'),
                      ),
                    ],
                    if (d.esDesactivado)
                      FilledButton.icon(
                        onPressed: _procesando
                            ? null
                            : () => _accion(
                                d,
                                accion: 'reactivar',
                                titulo: 'Reactivar sensor',
                                mensaje:
                                    'Se generará un token nuevo y el sensor '
                                    'volverá a enviar lecturas.',
                                boton: 'Reactivar',
                                exito: 'Sensor reactivado.',
                              ),
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('Reactivar'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _procesando
                            ? null
                            : () => _accion(
                                d,
                                accion: 'desactivar',
                                titulo: 'Desactivar sensor',
                                mensaje:
                                    '${d.codigoHardware} dejará de aceptar '
                                    'lecturas hasta que lo reactives.',
                                boton: 'Desactivar',
                                exito: 'Sensor desactivado.',
                                peligro: true,
                              ),
                        icon: const Icon(Icons.block_rounded),
                        label: const Text('Desactivar'),
                      ),
                  ],
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 14, color: scheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontSize: 14, color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Última lectura, batería y señal; el notifier la refresca cada pocos segundos.
class _EnVivo extends StatelessWidget {
  const _EnVivo({required this.sensor});

  final Dispositivo sensor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pct = sensor.punto?.porcentajeLlenado;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.circle, size: 10, color: scheme.primary),
              const SizedBox(width: 6),
              const Text(
                'Lectura en vivo',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                sensor.esDesactivado ? 'Desactivado' : sensor.sinReportarTexto,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                sensor.sinLecturas
                    ? 'Sin lecturas aún'
                    : pct == null
                    ? '—'
                    : '$pct %',
                style: TextStyle(
                  fontSize: sensor.sinLecturas ? 24 : 40,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                sensor.ultimaDistanciaCm == null
                    ? 'Sin distancia'
                    : '${sensor.ultimaDistanciaCm!.toStringAsFixed(1)} cm al residuo',
                style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 4,
            children: <Widget>[
              _Dato(
                Icons.battery_5_bar_rounded,
                sensor.bateriaVoltaje == null
                    ? 'Batería: sin dato'
                    : 'Batería: ${sensor.bateriaVoltaje!.toStringAsFixed(2)} V'
                          '${sensor.bateriaPorcentaje == null ? '' : ' (${sensor.bateriaPorcentaje} %)'}',
              ),
              _Dato(
                Icons.network_wifi_rounded,
                'Señal: ${sensor.senalEtiqueta}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(icono, size: 18),
      const SizedBox(width: 6),
      Text(texto, style: const TextStyle(fontSize: 14)),
    ],
  );
}

class _Calibracion extends StatelessWidget {
  const _Calibracion({
    required this.sensor,
    required this.procesando,
    required this.onCalibrar,
    required this.onEditar,
  });

  final Dispositivo sensor;
  final bool procesando;
  final VoidCallback onCalibrar;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Calibración',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Altura del contenedor: ${sensor.alturaContenedorCm.toStringAsFixed(0)} cm · '
          'distancia de lleno: ${sensor.distanciaLlenoCm.toStringAsFixed(0)} cm · '
          'zona ciega: ${sensor.zonaCiegaCm.toStringAsFixed(0)} cm\n'
          '${sensor.tipoSensorEtiqueta} · ${sensor.conectividadEtiqueta} · '
          'lee cada ${sensor.intervaloLecturaSeg ~/ 60} min'
          '${sensor.firmwareVersion == null ? '' : ' · firmware ${sensor.firmwareVersion}'}',
          style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.tonalIcon(
              onPressed:
                  procesando ||
                      sensor.ultimaDistanciaCm == null ||
                      !sensor.esActivo
                  ? null
                  : onCalibrar,
              icon: const Icon(Icons.straighten_rounded),
              label: const Text('Calibrar vacío'),
            ),
            OutlinedButton.icon(
              onPressed: procesando ? null : onEditar,
              icon: const Icon(Icons.tune_rounded),
              label: const Text('Editar calibración'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Historial extends StatelessWidget {
  const _Historial({required this.lecturas});

  final List<LecturaDeSensor> lecturas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text(
          'Últimas lecturas',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        if (lecturas.isEmpty)
          Text(
            'Todavía no hay lecturas.',
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
          ),
        for (final LecturaDeSensor l in lecturas)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: <Widget>[
                Icon(
                  l.valida
                      ? Icons.check_circle_outline_rounded
                      : Icons.error_outline_rounded,
                  size: 18,
                  color: l.valida ? scheme.primary : scheme.error,
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 120,
                  child: Text(
                    l.medidoEn == null
                        ? '—'
                        : '${fechaCorta(l.medidoEn!.toLocal().toIso8601String())} ${horaCorta(l.medidoEn!)}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                Expanded(
                  child: Text(
                    l.valida
                        ? '${l.porcentajeLlenado} % · ${l.distanciaCm?.toStringAsFixed(1) ?? '—'} cm'
                        : 'Descartada: ${l.motivoEtiqueta}'
                              '${l.distanciaCm == null ? '' : ' (${l.distanciaCm!.toStringAsFixed(1)} cm)'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: l.valida ? null : scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EditarCalibracionDialog extends StatefulWidget {
  const _EditarCalibracionDialog({required this.sensor});

  final Dispositivo sensor;

  @override
  State<_EditarCalibracionDialog> createState() =>
      _EditarCalibracionDialogState();
}

class _EditarCalibracionDialogState extends State<_EditarCalibracionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _altura = TextEditingController(
    text: widget.sensor.alturaContenedorCm.toStringAsFixed(0),
  );
  late final TextEditingController _lleno = TextEditingController(
    text: widget.sensor.distanciaLlenoCm.toStringAsFixed(0),
  );
  late final TextEditingController _intervalo = TextEditingController(
    text: (widget.sensor.intervaloLecturaSeg ~/ 60).toString(),
  );
  late String _tipo = widget.sensor.tipoSensor;

  @override
  void dispose() {
    _altura.dispose();
    _lleno.dispose();
    _intervalo.dispose();
    super.dispose();
  }

  String? _rango(String? v, double min, double max, String campo) {
    final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
    // `double.tryParse` acepta "NaN" e "Infinity", que no cumplen ningún
    // `<`/`>` y luego harían fallar `.round()`.
    if (n == null || !n.isFinite || n < min || n > max) {
      return '$campo entre ${min.toStringAsFixed(0)} y ${max.toStringAsFixed(0)}.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar calibración'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              EcoSelectField<String>(
                label: 'Modelo de sensor',
                value: _tipo,
                options: const <String, String>{
                  'jsn_sr04t': 'JSN-SR04T (zona ciega ~20 cm)',
                  'hc_sr04': 'HC-SR04 (zona ciega ~2 cm)',
                },
                onChanged: (String v) => setState(() => _tipo = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _altura,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Altura del contenedor (cm)',
                ),
                validator: (String? v) => _rango(v, 30, 500, 'La altura'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _lleno,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Distancia con el contenedor lleno (cm)',
                ),
                validator: (String? v) => _rango(v, 0, 200, 'La distancia'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _intervalo,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Intervalo de lectura (min)',
                ),
                validator: (String? v) => _rango(v, 1, 1440, 'El intervalo'),
              ),
            ],
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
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
            Navigator.of(context).pop(<String, Object?>{
              'tipo_sensor': _tipo,
              'altura_contenedor_cm': double.parse(
                _altura.text.trim().replaceAll(',', '.'),
              ),
              'distancia_lleno_cm': double.parse(
                _lleno.text.trim().replaceAll(',', '.'),
              ),
              'intervalo_lectura_seg':
                  (double.parse(_intervalo.text.trim().replaceAll(',', '.')) *
                          60)
                      .round(),
            });
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Lista de puntos libres con búsqueda por nombre o dirección.
class _ElegirPuntoDialog extends StatefulWidget {
  const _ElegirPuntoDialog({required this.puntos});

  final List<PuntoReciclaje> puntos;

  @override
  State<_ElegirPuntoDialog> createState() => _ElegirPuntoDialogState();
}

class _ElegirPuntoDialogState extends State<_ElegirPuntoDialog> {
  final TextEditingController _buscador = TextEditingController();
  String _consulta = '';

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  static String _normalizar(String texto) {
    const conTilde = 'áéíóúüñ';
    const sinTilde = 'aeiouun';
    final buffer = StringBuffer();
    for (final rune in texto.toLowerCase().runes) {
      final c = String.fromCharCode(rune);
      final i = conTilde.indexOf(c);
      buffer.write(i >= 0 ? sinTilde[i] : c);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final palabras = _normalizar(_consulta)
        .split(RegExp(r'\s+'))
        .where((String s) => s.isNotEmpty)
        .toList();
    final filtrados = widget.puntos.where((PuntoReciclaje p) {
      final texto = _normalizar('${p.nombre} ${p.direccion}');
      return palabras.every(texto.contains);
    }).toList();

    return AlertDialog(
      title: const Text('Mover a otro punto'),
      contentPadding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: 'Buscar por nombre o dirección',
                  helperText:
                      '${filtrados.length} de ${widget.puntos.length} puntos',
                  suffixIcon: _consulta.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _buscador.clear();
                            setState(() => _consulta = '');
                          },
                        ),
                ),
                controller: _buscador,
                onChanged: (String v) => setState(() => _consulta = v),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: widget.puntos.isEmpty
                  ? const Center(
                      child: Text('No hay puntos activos sin sensor.'),
                    )
                  : filtrados.isEmpty
                  ? const Center(child: Text('Ningún punto coincide.'))
                  : ListView.builder(
                      itemCount: filtrados.length,
                      itemBuilder: (BuildContext ctx, int i) {
                        final p = filtrados[i];
                        return ListTile(
                          title: Text(p.nombre),
                          subtitle: Text(p.direccion),
                          onTap: () => Navigator.of(context).pop(p.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
