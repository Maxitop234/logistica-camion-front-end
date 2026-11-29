/// Periodo en que se pacta el arriendo de un camión.
enum PeriodoArriendo {
  dia('Día', 'día'),
  semana('Semana', 'semana'),
  mes('Mes', 'mes');

  const PeriodoArriendo(this.etiqueta, this.unidad);

  /// El valor de la API es el nombre del elemento (`dia`, `semana`, `mes`).
  static PeriodoArriendo desdeApi(Object? valor) =>
      values.asNameMap()[valor] ?? dia;

  final String etiqueta;
  final String unidad;

  /// Costo por día en [fecha]; el mensual se reparte en los días de ese mes.
  double costoDiario(int monto, DateTime fecha) => switch (this) {
    dia => monto.toDouble(),
    semana => monto / 7,
    mes => monto / DateTime(fecha.year, fecha.month + 1, 0).day,
  };
}

/// Pesos con separador de miles: `$1.900.000`.
String pesos(num valor) {
  final digitos = valor.round().toString();
  return '\$${digitos.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.')}';
}
