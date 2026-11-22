import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/eco_card_grid.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../application/dispositivos_notifiers.dart';
import '../domain/dispositivo.dart';
import 'estado_sensor_chip.dart';
import 'sensor_detalle_dialog.dart';
import 'vincular_sensor_dialog.dart';

/// Gestión de sensores IoT: estado de cada uno, sensores nuevos por vincular y
/// acceso al detalle (calibración, lectura en vivo, acciones).
class SensoresScreen extends ConsumerStatefulWidget {
  const SensoresScreen({super.key});

  @override
  ConsumerState<SensoresScreen> createState() => _SensoresScreenState();
}

class _SensoresScreenState extends ConsumerState<SensoresScreen> {
  bool _simulando = false;

  Future<void> _completarSimulador() async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _simulando = true);
    try {
      final n = await ref
          .read(dispositivosProvider.notifier)
          .completarSimulador();
      showEcoSnackBar(
        messenger,
        'Simulador: $n lecturas enviadas.',
        zoom: zoom,
      );
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _simulando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sensores = ref.watch(dispositivosProvider);

    return Column(
      children: <Widget>[
        EcoEncabezadoSeccion(
          titulo: 'Sensores',
          descripcion:
              'Estado de los sensores de llenado. Un sensor nuevo se anuncia '
              'solo; aquí lo apruebas con el código de su etiqueta y eliges su '
              'punto. Nadie maneja tokens.',
          acciones: <Widget>[
            FilledButton.icon(
              onPressed: () => showVincularSensorDialog(context),
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text('Vincular sensor'),
            ),
            if (ref.watch(modoDemoProvider))
              OutlinedButton.icon(
                onPressed: _simulando ? null : _completarSimulador,
                icon: const Icon(Icons.science_outlined),
                label: const Text('Completar lecturas simuladas'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.espacioM),
        Expanded(
          child: sensores.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException ? e.message : 'No se pudo cargar.',
              onRetry: () => ref.invalidate(dispositivosProvider),
            ),
            data: _contenido,
          ),
        ),
      ],
    );
  }

  Widget _contenido(List<Dispositivo> lista) {
    final pendientes = lista.where((Dispositivo d) => d.esPendiente).toList();
    final resto = lista.where((Dispositivo d) => !d.esPendiente).toList();
    if (lista.isEmpty) {
      return const EcoEstadoVacio(
        mensaje: 'Aún no hay sensores. Cuando uno se anuncie aparecerá aquí.',
        icono: Icons.sensors_off_outlined,
      );
    }
    return ListView(
      children: <Widget>[
        if (pendientes.isNotEmpty) ...<Widget>[
          _Titulo('Sensores nuevos por vincular (${pendientes.length})'),
          for (final Dispositivo d in pendientes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.espacioS),
              child: _PendienteCard(sensor: d),
            ),
          const SizedBox(height: AppTheme.espacioM),
        ],
        if (resto.isNotEmpty) ...<Widget>[
          _Titulo('Sensores vinculados (${resto.length})'),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints c) {
              const separacion = 14.0;
              final columnas = EcoCardGrid.columnasPara(c.maxWidth);
              final ancho =
                  (c.maxWidth - separacion * (columnas - 1)) / columnas;
              return Wrap(
                spacing: separacion,
                runSpacing: separacion,
                children: <Widget>[
                  for (final Dispositivo d in resto)
                    SizedBox(
                      width: ancho,
                      child: _SensorCard(sensor: d),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppTheme.espacioS),
    child: Text(
      texto,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    ),
  );
}

class _PendienteCard extends StatelessWidget {
  const _PendienteCard({required this.sensor});

  final Dispositivo sensor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            const Icon(Icons.hourglass_top_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    sensor.codigoHardware,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${sensor.tipoSensorEtiqueta} · ${sensor.conectividadEtiqueta}'
                    '${sensor.firmwareVersion == null ? '' : ' · firmware ${sensor.firmwareVersion}'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => showVincularSensorDialog(
                context,
                codigoHardware: sensor.codigoHardware,
              ),
              child: const Text('Vincular'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({required this.sensor});

  final Dispositivo sensor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showSensorDetalleDialog(context, sensor.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      sensor.codigoHardware,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  EstadoSensorChip(estado: sensor.estadoConexion),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                sensor.punto?.nombre ?? 'Sin punto asignado',
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              EcoDatoFila(
                icon: Icons.water_drop_outlined,
                etiqueta: 'Llenado',
                valor: sensor.sinLecturas
                    ? 'Sin lecturas aún'
                    : sensor.punto?.porcentajeLlenado == null
                    ? 'Sin lectura'
                    : '${sensor.punto!.porcentajeLlenado} %',
              ),
              const SizedBox(height: 4),
              EcoDatoFila(
                icon: Icons.schedule_rounded,
                etiqueta: 'Último reporte',
                valor: sensor.esDesactivado
                    ? 'Desactivado'
                    : sensor.sinReportarTexto,
              ),
              const SizedBox(height: 4),
              EcoDatoFila(
                icon: Icons.battery_5_bar_rounded,
                etiqueta: 'Batería',
                valor: sensor.bateriaVoltaje == null
                    ? 'Sin dato'
                    : '${sensor.bateriaVoltaje!.toStringAsFixed(2)} V'
                          '${sensor.bateriaPorcentaje == null ? '' : ' (${sensor.bateriaPorcentaje} %)'}',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
