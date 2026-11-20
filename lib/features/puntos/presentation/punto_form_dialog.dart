import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/puntos_notifiers.dart';
import '../data/puntos_repository.dart';
import '../domain/punto_reciclaje.dart';

const GeoPunto _centroTemucoDefault = GeoPunto(-38.7359, -72.5904);

/// Diálogo administrativo para crear un punto de reciclaje o editar [punto].
Future<PuntoReciclaje?> showPuntoFormDialog(
  BuildContext context, {
  PuntoReciclaje? punto,
  GeoPunto? posicionInicial,
}) => showEcoDialog<PuntoReciclaje>(
  context: context,
  builder: (BuildContext ctx) => _PuntoFormDialog(
    punto: punto,
    posicionInicial: posicionInicial,
    esPropuestaChofer: false,
  ),
);

/// Diálogo del chofer para proponer un nuevo punto de reciclaje ubicándolo en
/// OpenStreetMap (con coordenadas editables opcionalmente).
Future<bool?> showProponerPuntoDialog(
  BuildContext context, {
  GeoPunto? posicionInicial,
}) => showEcoDialog<bool>(
  context: context,
  builder: (BuildContext ctx) => _PuntoFormDialog(
    posicionInicial: posicionInicial,
    esPropuestaChofer: true,
  ),
);

class _PuntoFormDialog extends ConsumerStatefulWidget {
  const _PuntoFormDialog({
    this.punto,
    this.posicionInicial,
    required this.esPropuestaChofer,
  });

  final PuntoReciclaje? punto;
  final GeoPunto? posicionInicial;
  final bool esPropuestaChofer;

  @override
  ConsumerState<_PuntoFormDialog> createState() => _PuntoFormDialogState();
}

class _PuntoFormDialogState extends ConsumerState<_PuntoFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _direccion;
  late final TextEditingController _lat;
  late final TextEditingController _lng;
  late final TextEditingController _porcentaje;
  late final TextEditingController _altura;
  late final TextEditingController _sensorCodigo;
  late final TextEditingController _observacion;
  late TipoPunto _tipo;
  late GeoPunto _posicion;
  bool _guardando = false;
  String? _error;

  bool get _esEdicion => widget.punto != null && !widget.esPropuestaChofer;

  @override
  void initState() {
    super.initState();
    final p = widget.punto;
    _posicion = p?.posicion ?? widget.posicionInicial ?? _centroTemucoDefault;
    _nombre = TextEditingController(text: p?.nombre);
    _direccion = TextEditingController(text: p?.direccion);
    _lat = TextEditingController(text: _posicion.latitud.toStringAsFixed(6));
    _lng = TextEditingController(text: _posicion.longitud.toStringAsFixed(6));
    _porcentaje = TextEditingController(
      text: (p?.porcentajeLlenado ?? 0).toString(),
    );
    _altura = TextEditingController(
      text: (p?.alturaContenedorCm ?? 120).toStringAsFixed(0),
    );
    _sensorCodigo = TextEditingController(text: p?.sensorCodigo);
    _observacion = TextEditingController();
    _tipo = p?.tipoPunto ?? TipoPunto.calle;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    _lat.dispose();
    _lng.dispose();
    _porcentaje.dispose();
    _altura.dispose();
    _sensorCodigo.dispose();
    _observacion.dispose();
    super.dispose();
  }

  void _fijarPosicion(GeoPunto nuevo) {
    setState(() {
      _posicion = nuevo;
      _lat.text = nuevo.latitud.toStringAsFixed(6);
      _lng.text = nuevo.longitud.toStringAsFixed(6);
    });
  }

  void _sincronizarDesdeCampos() {
    final lat = double.tryParse(_lat.text.trim().replaceAll(',', '.'));
    final lng = double.tryParse(_lng.text.trim().replaceAll(',', '.'));
    if (lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180) {
      setState(() => _posicion = GeoPunto(lat, lng));
    }
  }

  String? _requerido(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) {
      return 'Campo obligatorio';
    }
    if (t.length < 3) {
      return 'Escribe al menos 3 caracteres';
    }
    return null;
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    final lat = double.parse(_lat.text.trim().replaceAll(',', '.'));
    final lng = double.parse(_lng.text.trim().replaceAll(',', '.'));

    setState(() {
      _guardando = true;
      _error = null;
    });

    try {
      if (widget.esPropuestaChofer) {
        final obs = _observacion.text.trim();
        await ref.read(puntosRepositoryProvider).proponerPunto(
          <String, Object?>{
            'nombre': _nombre.text.trim(),
            'direccion': _direccion.text.trim(),
            'tipo_punto': _tipo.name,
            'latitud': lat,
            'longitud': lng,
            if (obs.isNotEmpty) 'observacion': obs,
          },
        );
        if (mounted) {
          Navigator.of(context).pop(true);
          showEcoSnackBar(
            messenger,
            'Propuesta enviada al administrador para revisión.',
            zoom: zoom,
          );
        }
        return;
      }

      final sensor = _sensorCodigo.text.trim();
      final datos = <String, Object?>{
        'nombre': _nombre.text.trim(),
        'direccion': _direccion.text.trim(),
        'tipo_punto': _tipo.name,
        'latitud': lat,
        'longitud': lng,
        'porcentaje_llenado': int.parse(_porcentaje.text.trim()),
        'altura_contenedor_cm': double.parse(
          _altura.text.trim().replaceAll(',', '.'),
        ),
        'sensor_codigo': sensor.isEmpty ? null : sensor,
      };

      final PuntoReciclaje resultado;
      if (_esEdicion) {
        resultado = await ref
            .read(puntosAdminProvider.notifier)
            .actualizar(widget.punto!.id, datos);
      } else {
        resultado = await ref.read(puntosAdminProvider.notifier).crear(datos);
      }

      if (mounted) {
        Navigator.of(context).pop(resultado);
        showEcoSnackBar(
          messenger,
          _esEdicion
              ? 'Punto «${resultado.nombre}» actualizado.'
              : 'Punto «${resultado.nombre}» creado en el mapa.',
          zoom: zoom,
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _guardando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final titulo = widget.esPropuestaChofer
        ? 'Proponer nuevo punto'
        : _esEdicion
        ? 'Editar punto de reciclaje'
        : 'Nuevo punto de reciclaje';

    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      title: Text(titulo),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: <Widget>[
                Text(
                  'Toca cualquier lugar del mapa para ajustar la ubicación del marcador.',
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                EcoMap(
                  semanticLabel: 'Selector de ubicación del punto',
                  mostrarFlechas: false,
                  permitirPantallaCompleta: false,
                  onMapTap: _fijarPosicion,
                  marcadores: <MapaMarcador>[
                    MapaMarcador(
                      posicion: _posicion,
                      descripcion: 'Ubicación seleccionada',
                      fondo: scheme.primary,
                      texto: scheme.onPrimary,
                      borde: scheme.surface,
                      icono: Icons.add_location_alt_rounded,
                      destacado: true,
                    ),
                  ],
                ),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _lat,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Latitud'),
                        onChanged: (_) => _sincronizarDesdeCampos(),
                        validator: (String? v) {
                          final n = double.tryParse(
                            (v ?? '').trim().replaceAll(',', '.'),
                          );
                          return (n == null || n < -90 || n > 90)
                              ? 'Latitud inválida'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _lng,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Longitud',
                        ),
                        onChanged: (_) => _sincronizarDesdeCampos(),
                        validator: (String? v) {
                          final n = double.tryParse(
                            (v ?? '').trim().replaceAll(',', '.'),
                          );
                          return (n == null || n < -180 || n > 180)
                              ? 'Longitud inválida'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                TextFormField(
                  controller: _nombre,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del punto',
                    hintText: 'Ej. Los Aromos',
                  ),
                  validator: _requerido,
                ),
                EcoSelectField<TipoPunto>(
                  label: 'Tipo de punto',
                  value: _tipo,
                  options: <TipoPunto, String>{
                    for (final TipoPunto t in TipoPunto.values) t: t.etiqueta,
                  },
                  onChanged: (TipoPunto t) => setState(() => _tipo = t),
                ),
                TextFormField(
                  controller: _direccion,
                  decoration: const InputDecoration(
                    labelText: 'Dirección o referencia',
                    hintText: 'Ej. Av. Alemania 1250',
                  ),
                  validator: _requerido,
                ),
                if (widget.esPropuestaChofer)
                  TextFormField(
                    controller: _observacion,
                    maxLines: 2,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Observación (opcional)',
                      hintText: 'Ej. Portón principal',
                    ),
                  )
                else ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextFormField(
                          controller: _porcentaje,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Nivel (%)',
                          ),
                          validator: (String? v) {
                            final n = int.tryParse((v ?? '').trim());
                            return (n == null || n < 0 || n > 100)
                                ? 'Entre 0 y 100'
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _altura,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Altura (cm)',
                          ),
                          validator: (String? v) {
                            final n = double.tryParse(
                              (v ?? '').trim().replaceAll(',', '.'),
                            );
                            return (n == null || n < 30 || n > 500)
                                ? 'Entre 30 y 500'
                                : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    controller: _sensorCodigo,
                    decoration: const InputDecoration(
                      labelText: 'Código ESP32 (opcional)',
                      hintText: 'Ej. ESP32-P001',
                    ),
                  ),
                ],
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(fontSize: 14, color: scheme.error),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: Text(
            widget.esPropuestaChofer
                ? 'Enviar propuesta'
                : _esEdicion
                ? 'Guardar cambios'
                : 'Crear punto',
          ),
        ),
      ],
    );
  }
}
