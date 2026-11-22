import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/widgets/eco_map.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../rutas/domain/ruta_activa.dart';
import '../application/puntos_notifiers.dart';
import '../data/geocodificacion_repository.dart';
import '../data/puntos_repository.dart';
import '../domain/punto_reciclaje.dart';
import '../domain/sector.dart';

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

  /// Sector real elegido (`sector_id`). Al crear, `null` deja que la API
  /// asigne el del punto más cercano y lo marque para revisión.
  int? _sectorId;

  /// Nivel con que se abrió el formulario; si no cambia, no se reenvía (así
  /// editar otros datos no registra un ajuste manual del nivel).
  late final String _porcentajeInicial;
  late GeoPunto _posicion;
  late bool _nombreAutomatico;

  Timer? _debounceTimer;
  int _consultaSeq = 0;
  bool _consultandoUbicacion = false;
  bool _sinResultadoUbicacion = false;
  bool _aplicandoAutomatico = false;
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
    // Un punto nuevo o nunca medido abre con el nivel vacío ("sin medición").
    _porcentajeInicial = p == null || p.sinMedicion
        ? ''
        : p.porcentajeLlenado.toString();
    _porcentaje = TextEditingController(text: _porcentajeInicial);
    _altura = TextEditingController(
      text: (p?.alturaContenedorCm ?? 120).toStringAsFixed(0),
    );
    _sensorCodigo = TextEditingController(text: p?.sensorCodigo);
    _observacion = TextEditingController();
    _tipo = p?.tipoPunto ?? TipoPunto.calle;
    _sectorId = p?.sectorId;
    // Nuevo punto o propuesta del chofer: activado por defecto.
    // Edición de punto existente: respeta el valor guardado.
    _nombreAutomatico = _esEdicion ? (p?.nombreAutomatico ?? false) : true;

    if (!_esEdicion && _nombreAutomatico) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _nombreAutomatico) {
          _programarGeocodificacion();
        }
      });
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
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

  void _programarGeocodificacion() {
    _debounceTimer?.cancel();
    if (!_nombreAutomatico) {
      return;
    }
    final espera = ref.read(debounceGeocodificacionProvider);
    final objetivo = _posicion;
    _debounceTimer = Timer(espera, () {
      if (mounted && _nombreAutomatico) {
        unawaited(_consultarUbicacion(objetivo));
      }
    });
  }

  Future<void> _consultarUbicacion(GeoPunto coord) async {
    final seq = ++_consultaSeq;
    setState(() {
      _consultandoUbicacion = true;
      _sinResultadoUbicacion = false;
    });

    final resultado = await ref
        .read(geocodificacionRepositoryProvider)
        .inversa(coord.latitud, coord.longitud);

    if (!mounted || seq != _consultaSeq || !_nombreAutomatico) {
      return;
    }

    if (resultado.tieneDatos) {
      _aplicandoAutomatico = true;
      if (resultado.nombre != null && resultado.nombre!.isNotEmpty) {
        _nombre.text = resultado.nombre!;
      }
      if (resultado.direccion != null && resultado.direccion!.isNotEmpty) {
        _direccion.text = resultado.direccion!;
      }
      _aplicandoAutomatico = false;
      setState(() {
        _consultandoUbicacion = false;
        _sinResultadoUbicacion = false;
      });
      return;
    }

    // Sin resultados o error: conserva el nombre y dirección actuales y avisa.
    setState(() {
      _consultandoUbicacion = false;
      _sinResultadoUbicacion = true;
    });
  }

  void _cambiarModoAutomatico(bool activar) {
    if (activar) {
      setState(() {
        _nombreAutomatico = true;
        _sinResultadoUbicacion = false;
      });
      _programarGeocodificacion();
      return;
    }
    _debounceTimer?.cancel();
    _consultaSeq++;
    setState(() {
      _nombreAutomatico = false;
      _consultandoUbicacion = false;
      _sinResultadoUbicacion = false;
    });
  }

  void _alEditarNombreManual(String _) {
    if (_aplicandoAutomatico || !_nombreAutomatico) {
      return;
    }
    // El usuario escribió manualmente: pasa a modo manual para no sobrescribir.
    _debounceTimer?.cancel();
    _consultaSeq++;
    setState(() {
      _nombreAutomatico = false;
      _consultandoUbicacion = false;
      _sinResultadoUbicacion = false;
    });
  }

  void _fijarPosicion(GeoPunto nuevo) {
    setState(() {
      _posicion = nuevo;
      _lat.text = nuevo.latitud.toStringAsFixed(6);
      _lng.text = nuevo.longitud.toStringAsFixed(6);
    });
    if (_nombreAutomatico) {
      _programarGeocodificacion();
    }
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
      final cambio =
          (lat - _posicion.latitud).abs() > 1e-7 ||
          (lng - _posicion.longitud).abs() > 1e-7;
      setState(() => _posicion = GeoPunto(lat, lng));
      if (cambio && _nombreAutomatico) {
        _programarGeocodificacion();
      }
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
            'nombre_automatico': _nombreAutomatico,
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
      final nivel = _porcentaje.text.trim();
      // Sin nivel el punto queda "sin medición"; al editar solo se envía si cambió.
      final enviarNivel =
          nivel.isNotEmpty && (!_esEdicion || nivel != _porcentajeInicial);
      final datos = <String, Object?>{
        'nombre': _nombre.text.trim(),
        'nombre_automatico': _nombreAutomatico,
        'direccion': _direccion.text.trim(),
        'tipo_punto': _tipo.name,
        if (_sectorId != null) 'sector_id': _sectorId,
        'latitud': lat,
        'longitud': lng,
        if (enviarNivel) 'porcentaje_llenado': int.parse(nivel),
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

  /// Selector con los sectores reales de la API (`GET /sectores?activo=1`).
  Widget _campoSector(ColorScheme scheme) {
    final sectorActualId = widget.punto?.sectorId;
    final sectorActualNombre = widget.punto?.sector;

    return ref
        .watch(sectoresProvider)
        .when(
          data: (List<Sector> sectores) {
            final opciones = <int?, String>{
              // Al crear, sin sector la API asigna el más cercano y lo deja por
              // revisar; al editar solo se ofrece si el punto aún no tiene uno.
              if (!_esEdicion)
                null: 'Automático (el más cercano, queda por revisar)'
              else if (sectorActualId == null)
                null: 'Sin sector',
              for (final Sector s in sectores) s.id: s.etiqueta,
              if (sectorActualId != null &&
                  !sectores.any((Sector s) => s.id == sectorActualId))
                sectorActualId: sectorActualNombre ?? 'Sector actual',
            };
            return EcoSelectField<int?>(
              label: 'Sector',
              value: _sectorId,
              options: opciones,
              onChanged: (int? id) => setState(() => _sectorId = id),
            );
          },
          loading: () => Row(
            children: <Widget>[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(
                'Cargando sectores...',
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          error: (Object error, StackTrace stackTrace) => Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _esEdicion
                      ? 'No se pudieron cargar los sectores; el sector no cambiará.'
                      : 'No se pudieron cargar los sectores; se asignará el más cercano.',
                  style: TextStyle(fontSize: 14, color: scheme.error),
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(sectoresProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        );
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
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _guardando
                      ? null
                      : () => _cambiarModoAutomatico(!_nombreAutomatico),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Nombre automático',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _nombreAutomatico
                                    ? 'Actualiza nombre y dirección al mover el marcador'
                                    : 'Modo manual: mover el marcador no cambia el nombre',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Switch(
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          value: _nombreAutomatico,
                          onChanged: _guardando ? null : _cambiarModoAutomatico,
                        ),
                      ],
                    ),
                  ),
                ),
                TextFormField(
                  controller: _nombre,
                  onChanged: _alEditarNombreManual,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del punto',
                    hintText: 'Ej. Los Aromos',
                  ),
                  validator: _requerido,
                ),
                if (_consultandoUbicacion)
                  Row(
                    children: <Widget>[
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Consultando ubicación en OpenStreetMap...',
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  )
                else if (_sinResultadoUbicacion)
                  Text(
                    'No se pudo obtener el nombre de esta ubicación; puedes escribirlo',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.error,
                    ),
                  )
                else if (_nombreAutomatico)
                  Text(
                    'Nombre automático según OpenStreetMap',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                EcoSelectField<TipoPunto>(
                  label: 'Tipo de punto',
                  value: _tipo,
                  options: <TipoPunto, String>{
                    for (final TipoPunto t in TipoPunto.values) t: t.etiqueta,
                  },
                  onChanged: (TipoPunto t) => setState(() => _tipo = t),
                ),
                if (!widget.esPropuestaChofer) _campoSector(scheme),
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
                            final texto = (v ?? '').trim();
                            if (texto.isEmpty) {
                              return null;
                            }
                            final n = int.tryParse(texto);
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
                  Text(
                    'Deja el nivel vacío si el punto aún no se ha medido: '
                    'quedará como «sin medición».',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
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
            _guardando
                ? 'Guardando...'
                : widget.esPropuestaChofer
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
