import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/export/guardar_archivo.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/eco_card.dart';
import '../../../core/widgets/error_retry.dart';
import '../../../core/zoom/eco_overlays.dart';
import '../../../core/zoom/eco_scale.dart';
import '../../importaciones/data/importaciones_repository.dart';
import '../../importaciones/presentation/importar_dialog.dart';
import '../application/reportes_notifiers.dart';
import '../data/reportes_repository.dart';
import '../domain/reporte.dart';

/// Sección Reportes del administrador: vista previa de las tablas del sistema
/// (primeras filas) con filtros y orden; descarga de lo filtrado a Excel o CSV e
/// importación de planillas (con su plantilla).
class ReportesScreen extends ConsumerStatefulWidget {
  const ReportesScreen({super.key});

  @override
  ConsumerState<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends ConsumerState<ReportesScreen> {
  bool _descargando = false;

  /// Descarga un archivo y avisa dónde quedó.
  Future<void> _guardar(Future<ArchivoDescargado> Function() obtener) async {
    final messenger = ScaffoldMessenger.of(context);
    final zoom = EcoZoomScope.of(context);
    setState(() => _descargando = true);
    try {
      final archivo = await obtener();
      final destino = await ref.read(guardarArchivoProvider)(
        archivo.nombre ?? 'reporte',
        archivo.bytes,
        archivo.tipo,
      );
      showEcoSnackBar(messenger, destino, zoom: zoom);
    } on ApiException catch (e) {
      showEcoSnackBar(messenger, e.message, zoom: zoom);
    } finally {
      if (mounted) {
        setState(() => _descargando = false);
      }
    }
  }

  void _descargar(ConsultaReporte consulta, FormatoDescargaReporte formato) =>
      _guardar(
        () => ref.read(reportesRepositoryProvider).descargar(consulta, formato),
      );

  Future<void> _importar(TipoImportacion tipo) async {
    if (await showImportarDialog(context, tipo: tipo)) {
      ref.invalidate(vistaPreviaReporteProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(catalogoReportesProvider);
    final consulta = ref.watch(consultaReporteProvider);
    final listo = consulta != null && !_descargando;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          EcoEncabezadoSeccion(
            titulo: 'Reportes',
            descripcion:
                'Consulta las tablas del sistema con filtros, descarga lo que '
                'ves a Excel e importa planillas de choferes, camiones y '
                'puntos.',
            acciones: <Widget>[
              _MenuDeDescarga(
                habilitado: listo,
                onElegir: (FormatoDescargaReporte formato) =>
                    _descargar(consulta!, formato),
              ),
              _MenuDeImportacion(
                habilitado: !_descargando,
                onImportar: _importar,
                onPlantilla: (TipoImportacion tipo) => _guardar(
                  () => ref.read(reportesRepositoryProvider).plantilla(tipo),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.espacioL),
          catalogo.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppTheme.espacioL),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object e, StackTrace _) => ErrorRetry(
              message: e is ApiException
                  ? e.message
                  : 'No se pudieron cargar los reportes.',
              onRetry: () => ref.invalidate(catalogoReportesProvider),
            ),
            data: (List<TablaReporte> tablas) =>
                tablas.isEmpty || consulta == null
                ? const EcoEstadoVacio(mensaje: 'No hay tablas para consultar.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _PanelDeConsulta(tablas: tablas, consulta: consulta),
                      const SizedBox(height: AppTheme.espacioL),
                      _TablaVistaPrevia(consulta: consulta),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Botón con un menú; [hijos] son las opciones.
class _BotonConMenu extends StatelessWidget {
  const _BotonConMenu({
    required this.etiqueta,
    required this.icono,
    required this.hijos,
    required this.habilitado,
    this.principal = false,
  });

  final String etiqueta;
  final IconData icono;
  final List<Widget> hijos;
  final bool habilitado;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: hijos,
      builder: (BuildContext context, MenuController menu, Widget? _) {
        final alPulsar = habilitado
            ? () => menu.isOpen ? menu.close() : menu.open()
            : null;
        final contenido = Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(etiqueta),
            const SizedBox(width: AppTheme.espacioXs),
            const Icon(Icons.arrow_drop_down_rounded),
          ],
        );
        return principal
            ? FilledButton.icon(
                onPressed: alPulsar,
                icon: Icon(icono),
                label: contenido,
              )
            : OutlinedButton.icon(
                onPressed: alPulsar,
                icon: Icon(icono),
                label: contenido,
              );
      },
    );
  }
}

class _MenuDeDescarga extends StatelessWidget {
  const _MenuDeDescarga({required this.habilitado, required this.onElegir});

  final bool habilitado;
  final void Function(FormatoDescargaReporte formato) onElegir;

  @override
  Widget build(BuildContext context) {
    return _BotonConMenu(
      etiqueta: 'Descargar',
      icono: Icons.download_rounded,
      habilitado: habilitado,
      principal: true,
      hijos: <Widget>[
        MenuItemButton(
          leadingIcon: const Icon(Icons.grid_on_rounded),
          onPressed: () => onElegir(FormatoDescargaReporte.xlsx),
          child: const Text('Excel (.xlsx)'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.table_view_outlined),
          onPressed: () => onElegir(FormatoDescargaReporte.csv),
          child: const Text('CSV (.csv)'),
        ),
      ],
    );
  }
}

class _MenuDeImportacion extends StatelessWidget {
  const _MenuDeImportacion({
    required this.habilitado,
    required this.onImportar,
    required this.onPlantilla,
  });

  final bool habilitado;
  final void Function(TipoImportacion tipo) onImportar;
  final void Function(TipoImportacion tipo) onPlantilla;

  @override
  Widget build(BuildContext context) {
    return _BotonConMenu(
      etiqueta: 'Importar',
      icono: Icons.upload_file_rounded,
      habilitado: habilitado,
      hijos: <Widget>[
        for (final TipoImportacion tipo in TipoImportacion.values)
          MenuItemButton(
            leadingIcon: const Icon(Icons.upload_rounded),
            onPressed: () => onImportar(tipo),
            child: Text('Importar ${tipo.etiqueta}'),
          ),
        const Divider(),
        for (final TipoImportacion tipo in TipoImportacion.values)
          MenuItemButton(
            leadingIcon: const Icon(Icons.description_outlined),
            onPressed: () => onPlantilla(tipo),
            child: Text('Plantilla de ${tipo.etiqueta}'),
          ),
      ],
    );
  }
}

/// Tarjeta con qué consultar: la tabla (lista desplegable), el período y
/// los filtros de esa tabla.
class _PanelDeConsulta extends ConsumerWidget {
  const _PanelDeConsulta({required this.tablas, required this.consulta});

  final List<TablaReporte> tablas;
  final ConsultaReporte consulta;

  Future<void> _elegirFecha(
    BuildContext context,
    WidgetRef ref, {
    required bool esDesde,
  }) async {
    final hoy = DateTime.now();
    final elegida = await showEcoDatePicker(
      context: context,
      initialDate: esDesde ? consulta.desde : consulta.hasta,
      firstDate: DateTime(2024),
      lastDate: DateTime(hoy.year, hoy.month, hoy.day),
    );
    if (elegida == null) {
      return;
    }
    // Si el rango queda al revés, se mueve el otro extremo.
    final desde = esDesde
        ? elegida
        : (elegida.isBefore(consulta.desde) ? elegida : consulta.desde);
    final hasta = esDesde
        ? (elegida.isAfter(consulta.hasta) ? elegida : consulta.hasta)
        : elegida;
    ref.read(consultaReporteProvider.notifier).elegirPeriodo(desde, hasta);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(consultaReporteProvider.notifier);
    final tabla = consulta.tabla;
    final scheme = Theme.of(context).colorScheme;
    final titulo = Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontWeight: FontWeight.w800);
    final activos = consulta.filtros.length;

    return EcoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Qué consultar', style: titulo),
          const SizedBox(height: AppTheme.espacioM),
          Wrap(
            // Período alineado con el campo, no con su etiqueta.
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppTheme.espacioM,
            runSpacing: AppTheme.espacioM,
            children: <Widget>[
              _ConEtiqueta(
                etiqueta: 'Tabla',
                ancho: 340,
                child: DropdownButtonFormField<String>(
                  key: ValueKey<String>('tabla:${tabla.clave}'),
                  initialValue: tabla.clave,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.table_chart_outlined),
                  ),
                  items: <DropdownMenuItem<String>>[
                    for (final TablaReporte t in tablas)
                      DropdownMenuItem<String>(
                        value: t.clave,
                        child: Text(t.nombre, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (String? clave) {
                    final elegida = tablas.where(
                      (TablaReporte t) => t.clave == clave,
                    );
                    if (elegida.isNotEmpty) {
                      notifier.elegirTabla(elegida.first);
                    }
                  },
                ),
              ),
              if (tabla.usaPeriodo) ...<Widget>[
                OutlinedButton.icon(
                  onPressed: () => _elegirFecha(context, ref, esDesde: true),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    'Desde ${textoCeldaReporte(fechaTexto(consulta.desde))}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _elegirFecha(context, ref, esDesde: false),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    'Hasta ${textoCeldaReporte(fechaTexto(consulta.hasta))}',
                  ),
                ),
              ] else
                Padding(
                  // A media altura del campo.
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    'Datos actuales (sin período)',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          if (tabla.filtros.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppTheme.espacioL),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.espacioS,
              runSpacing: AppTheme.espacioS,
              children: <Widget>[
                Text('Filtros', style: titulo),
                if (activos > 0) ...<Widget>[
                  Text(
                    activos == 1 ? '· 1 activo' : '· $activos activos',
                    style: TextStyle(
                      fontSize: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: notifier.limpiarFiltros,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: const Text('Limpiar filtros'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppTheme.espacioM),
            Wrap(
              spacing: AppTheme.espacioM,
              runSpacing: AppTheme.espacioM,
              children: <Widget>[
                for (final FiltroReporte filtro in tabla.filtros)
                  _ConEtiqueta(
                    etiqueta: filtro.etiqueta,
                    ancho: 240,
                    child: filtro.tipo == TipoFiltroReporte.texto
                        ? _FiltroDeTexto(
                            // Se reconstruye al cambiar de tabla o al limpiar.
                            key: ValueKey<String>(
                              '${tabla.clave}:${filtro.clave}:${consulta.filtros[filtro.clave] ?? ''}',
                            ),
                            filtro: filtro,
                            valor: consulta.filtros[filtro.clave] ?? '',
                            onBuscar: (String v) =>
                                notifier.filtrar(filtro.clave, v),
                          )
                        : _FiltroDeSeleccion(
                            key: ValueKey<String>(
                              '${tabla.clave}:${filtro.clave}:${consulta.filtros[filtro.clave] ?? ''}',
                            ),
                            filtro: filtro,
                            valor: consulta.filtros[filtro.clave] ?? '',
                            onElegir: (String v) =>
                                notifier.filtrar(filtro.clave, v),
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Campo con su etiqueta arriba, fuera del borde (la etiqueta flotante del
/// tema queda montada sobre la línea del contorno). La etiqueta también se
/// anuncia a los lectores de pantalla.
class _ConEtiqueta extends StatelessWidget {
  const _ConEtiqueta({
    required this.etiqueta,
    required this.ancho,
    required this.child,
  });

  final String etiqueta;
  final double ancho;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Hasta [ancho]; en un celular angosto, lo que haya.
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: ancho),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(left: AppTheme.espacioXs),
            child: ExcludeSemantics(
              child: Text(
                etiqueta,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Semantics(label: etiqueta, child: child),
        ],
      ),
    );
  }
}

/// `AAAA-MM-DD` de una fecha local, para mostrarla como las celdas.
String fechaTexto(DateTime fecha) =>
    '${fecha.year.toString().padLeft(4, '0')}-'
    '${fecha.month.toString().padLeft(2, '0')}-'
    '${fecha.day.toString().padLeft(2, '0')}';

class _FiltroDeSeleccion extends StatelessWidget {
  const _FiltroDeSeleccion({
    super.key,
    required this.filtro,
    required this.valor,
    required this.onElegir,
  });

  final FiltroReporte filtro;
  final String valor;
  final void Function(String valor) onElegir;

  @override
  Widget build(BuildContext context) {
    final opciones = filtro.tipo == TipoFiltroReporte.booleano
        ? const <OpcionFiltroReporte>[
            OpcionFiltroReporte('1', 'Sí'),
            OpcionFiltroReporte('0', 'No'),
          ]
        : filtro.opciones;
    return DropdownButtonFormField<String>(
      initialValue: opciones.any((OpcionFiltroReporte o) => o.valor == valor)
          ? valor
          : '',
      isExpanded: true,
      decoration: const InputDecoration(),
      items: <DropdownMenuItem<String>>[
        const DropdownMenuItem<String>(value: '', child: Text('Todos')),
        for (final OpcionFiltroReporte o in opciones)
          DropdownMenuItem<String>(
            value: o.valor,
            child: Text(o.etiqueta, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (String? v) => onElegir(v ?? ''),
    );
  }
}

class _FiltroDeTexto extends StatefulWidget {
  const _FiltroDeTexto({
    super.key,
    required this.filtro,
    required this.valor,
    required this.onBuscar,
  });

  final FiltroReporte filtro;
  final String valor;
  final void Function(String valor) onBuscar;

  @override
  State<_FiltroDeTexto> createState() => _FiltroDeTextoState();
}

class _FiltroDeTextoState extends State<_FiltroDeTexto> {
  late final TextEditingController _texto = TextEditingController(
    text: widget.valor,
  );

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _texto,
      textInputAction: TextInputAction.search,
      maxLength: 100,
      decoration: InputDecoration(
        hintText: 'Buscar…',
        counterText: '',
        suffixIcon: IconButton(
          tooltip: 'Buscar',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => widget.onBuscar(_texto.text),
        ),
      ),
      onSubmitted: widget.onBuscar,
    );
  }
}

class _TablaVistaPrevia extends ConsumerWidget {
  const _TablaVistaPrevia({required this.consulta});

  final ConsultaReporte consulta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pagina = ref.watch(vistaPreviaReporteProvider);
    final notifier = ref.read(consultaReporteProvider.notifier);
    // Al cambiar de tabla no se muestran las filas de la anterior bajo los
    // filtros nuevos; dentro de la misma tabla sí, mientras carga la nueva.
    final previa = pagina.value;
    final datos =
        pagina.isLoading &&
            previa != null &&
            previa.columnas.isNotEmpty &&
            !listEquals(previa.columnas, consulta.tabla.columnas)
        ? null
        : previa;

    if (pagina.hasError && datos == null) {
      final e = pagina.error;
      return ErrorRetry(
        message: e is ApiException ? e.message : 'No se pudo cargar la tabla.',
        onRetry: () => ref.invalidate(vistaPreviaReporteProvider),
      );
    }
    if (datos == null) {
      return const Padding(
        padding: EdgeInsets.all(AppTheme.espacioL),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final columnas = datos.columnas.isEmpty
        ? consulta.tabla.columnas
        : datos.columnas;
    final ordenada = consulta.orden == null
        ? null
        : columnas.indexOf(consulta.orden!);
    final resumen = datos.incompleta
        ? 'Vista previa: primeras ${datos.filas.length} de ${datos.total} '
              'filas. Usa «Descargar» para obtener la tabla completa.'
        : datos.total == 1
        ? '1 fila.'
        : '${datos.total} filas.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: 4,
          child: pagina.isLoading ? const LinearProgressIndicator() : null,
        ),
        if (pagina.hasError)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTheme.espacioS),
            child: Text(
              'No se pudo actualizar la tabla. Se muestran los datos anteriores.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: scheme.error),
            ),
          ),
        if (datos.filas.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.espacioS),
            child: Text(
              resumen,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ),
        if (datos.filas.isEmpty)
          const EcoEstadoVacio(
            mensaje: 'No hay filas con este período y estos filtros.',
            icono: Icons.filter_alt_outlined,
          )
        else
          Card(
            // Recorta el encabezado a las esquinas redondeadas de la tarjeta.
            clipBehavior: Clip.antiAlias,
            child: _DesplazamientoHorizontal(
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll<Color>(
                  scheme.surfaceContainerHigh,
                ),
                columnSpacing: 20,
                horizontalMargin: 12,
                sortColumnIndex: ordenada == null || ordenada < 0
                    ? null
                    : ordenada,
                sortAscending: !consulta.descendente,
                columns: <DataColumn>[
                  for (final String columna in columnas)
                    DataColumn(
                      label: Text(
                        columna,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      tooltip: consulta.tabla.ordenables.contains(columna)
                          ? 'Ordenar por $columna'
                          : null,
                      onSort: consulta.tabla.ordenables.contains(columna)
                          ? (int _, bool _) => notifier.ordenarPor(columna)
                          : null,
                    ),
                ],
                rows: <DataRow>[
                  for (final List<Object?> fila in datos.filas)
                    DataRow(
                      cells: <DataCell>[
                        for (var i = 0; i < columnas.length; i++)
                          DataCell(
                            Text(
                              textoCeldaReporte(
                                i < fila.length ? fila[i] : null,
                              ),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Desplazamiento horizontal con la barra siempre visible: avisa que hay más
/// columnas a la derecha.
class _DesplazamientoHorizontal extends StatefulWidget {
  const _DesplazamientoHorizontal({required this.child});

  final Widget child;

  @override
  State<_DesplazamientoHorizontal> createState() =>
      _DesplazamientoHorizontalState();
}

class _DesplazamientoHorizontalState extends State<_DesplazamientoHorizontal> {
  final ScrollController _control = ScrollController();

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: _control,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _control,
        scrollDirection: Axis.horizontal,
        // Espacio para la barra bajo la última fila.
        padding: const EdgeInsets.only(bottom: AppTheme.espacioM),
        child: widget.child,
      ),
    );
  }
}
