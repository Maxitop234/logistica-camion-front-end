import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Explica qué puntos van primero cuando no entran todos.
const String ayudaCantidad =
    'Si pides menos que los disponibles, «Más llenos» toma Lleno antes que '
    'Alto, mayor porcentaje y, en empate, la lectura más antigua; «Más '
    'cercanos al chofer», los más próximos en línea recta.';

/// Barra y campo numérico sincronizados para una cantidad entera entre 1 y
/// [maximo]. Con [maximo] menor que 1 queda deshabilitado.
class ControlCantidad extends StatefulWidget {
  const ControlCantidad({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.maximo,
    required this.onCambio,
  });

  final String etiqueta;
  final int valor;
  final int maximo;
  final ValueChanged<int> onCambio;

  @override
  State<ControlCantidad> createState() => _ControlCantidadState();
}

class _ControlCantidadState extends State<ControlCantidad> {
  late final TextEditingController _texto = TextEditingController(
    text: '${widget.valor}',
  );
  final FocusNode _foco = FocusNode();
  String? _error;

  @override
  void initState() {
    super.initState();
    // Al salir del campo se muestra la cantidad vigente.
    _foco.addListener(() {
      if (!_foco.hasFocus) {
        setState(() {
          _error = null;
          _escribir(widget.valor);
        });
      }
    });
  }

  @override
  void didUpdateWidget(ControlCantidad anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.valor != widget.valor &&
        int.tryParse(_texto.text) != widget.valor) {
      _error = null;
      _escribir(widget.valor);
    }
  }

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _escribir(int n) => _texto.value = TextEditingValue(
    text: '$n',
    selection: TextSelection.collapsed(offset: '$n'.length),
  );

  void _alEscribir(String v) {
    final n = int.tryParse(v);
    if (n == null || n < 1) {
      setState(() => _error = 'Mínimo 1');
      return;
    }
    final valido = n > widget.maximo ? widget.maximo : n;
    setState(() => _error = null);
    if (valido != n) {
      _escribir(valido);
    }
    widget.onCambio(valido);
  }

  @override
  Widget build(BuildContext context) {
    final activo = widget.maximo >= 1;
    final tope = activo ? widget.maximo : 1;
    return Row(
      spacing: 8,
      children: <Widget>[
        Expanded(
          child: Slider(
            min: 1,
            max: tope.toDouble(),
            divisions: tope > 1 ? tope - 1 : null,
            value: widget.valor.clamp(1, tope).toDouble(),
            label: '${widget.valor}',
            semanticFormatterCallback: (double v) =>
                '${widget.etiqueta}: ${v.round()}',
            onChanged: activo && tope > 1
                ? (double v) => widget.onCambio(v.round())
                : null,
          ),
        ),
        SizedBox(
          width: 130,
          child: TextField(
            controller: _texto,
            focusNode: _foco,
            enabled: activo,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            onChanged: _alEscribir,
            decoration: InputDecoration(
              labelText: widget.etiqueta,
              errorText: _error,
            ),
          ),
        ),
      ],
    );
  }
}
