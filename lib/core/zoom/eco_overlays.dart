import 'package:flutter/material.dart';

import 'eco_scale.dart';
import 'zoomed_view.dart';

/// Capas que se abren encima de la vista (diálogos, selectores, avisos,
/// fechas) con la MISMA escala que el área de contenido desde la que se
/// abren. Todas las vistas deben usar estas funciones en vez de `showDialog`,
/// `showDatePicker` o `showSnackBar` directos.
///
/// (La escala base de pantallas anchas ya viene de [EcoRootScale]; aquí solo se
/// agrega el zoom que el usuario eligió para el contenido.)

/// Como `showDialog`, pero el diálogo sigue el zoom del contenido.
Future<T?> showEcoDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final zoom = EcoZoomScope.of(context);
  return showDialog<T>(
    context: context,
    // El alcance se repite dentro del diálogo para que lo que se abra desde
    // él (otra lista, un aviso) use el mismo zoom.
    builder: (BuildContext ctx) => EcoZoomScope(
      zoom: zoom,
      child: ecoZoomedTooltips(
        ctx,
        zoom,
        ZoomedView(
          scale: zoom / 100,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

/// Como `showDatePicker`, con el zoom del contenido.
Future<DateTime?> showEcoDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final zoom = EcoZoomScope.of(context);
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    builder: (BuildContext ctx, Widget? child) =>
        ZoomedView(scale: zoom / 100, child: child!),
  );
}

/// Muestra un aviso (snackbar) con texto y espacios al zoom del contenido.
/// Recibe el [messenger] y el [zoom] ya leídos (`ScaffoldMessenger.of` y
/// `EcoZoomScope.of`) para poder llamarlo después de un `await`.
void showEcoSnackBar(
  ScaffoldMessengerState messenger,
  String message, {
  int zoom = 100,
}) {
  final z = zoom / 100;
  messenger.showSnackBar(
    SnackBar(
      padding: EdgeInsets.symmetric(horizontal: 20 * z, vertical: 14 * z),
      content: Text(message, style: TextStyle(fontSize: 14 * z)),
    ),
  );
}

/// Tema de tooltips al zoom del contenido (los tooltips viven fuera de la
/// vista escalada, así que su texto y espacios se escalan con el tema).
Widget ecoZoomedTooltips(BuildContext context, int zoom, Widget child) {
  final z = zoom / 100;
  final theme = Theme.of(context);
  return TooltipTheme(
    data: TooltipThemeData(
      textStyle: TextStyle(
        fontSize: 14 * z,
        color: theme.colorScheme.onInverseSurface,
      ),
      padding: EdgeInsets.symmetric(horizontal: 12 * z, vertical: 8 * z),
      constraints: BoxConstraints(minHeight: 32 * z),
      decoration: BoxDecoration(
        color: theme.colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(8 * z),
      ),
    ),
    child: child,
  );
}

/// Campo de selección con el aspecto de un campo de texto. Al tocarlo abre
/// una lista en un diálogo ([showEcoDialog]) que sigue el zoom, en lugar de
/// la lista desplegable de Flutter (que no se puede escalar con el zoom).
class EcoSelectField<T> extends StatelessWidget {
  const EcoSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;

  /// Valor elegido; debe estar en [options] (o ser null si hay una opción null).
  final T value;

  /// Opciones: valor -> texto mostrado.
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  Future<void> _abrir(BuildContext context) async {
    final elegido = await showEcoDialog<_Eleccion<T>>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: Text(label),
        children: <Widget>[
          for (final MapEntry<T, String> o in options.entries)
            ListTile(
              title: Text(o.value),
              selected: o.key == value,
              trailing: o.key == value ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.of(ctx).pop(_Eleccion<T>(o.key)),
            ),
        ],
      ),
    );
    if (elegido != null) {
      onChanged(elegido.valor);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _abrir(context),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: const Icon(Icons.arrow_drop_down_rounded),
          ),
          child: Text(options[value] ?? ''),
        ),
      ),
    );
  }
}

/// Envuelve la opción elegida para distinguir "eligió null" de "cerró".
class _Eleccion<T> {
  const _Eleccion(this.valor);

  final T valor;
}
