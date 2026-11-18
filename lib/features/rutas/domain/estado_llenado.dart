/// Estados de llenado de un punto de reciclaje (`puntos.estado_llenado`).
enum EstadoLlenado {
  vacio('Vacío'),
  bajo('Bajo'),
  medio('Medio'),
  alto('Alto'),
  lleno('Lleno');

  const EstadoLlenado(this.etiqueta);

  final String etiqueta;

  /// `true` si el punto entra en la ruta (solo `alto` y `lleno`).
  bool get listoParaRecolectar =>
      this == EstadoLlenado.alto || this == EstadoLlenado.lleno;

  static EstadoLlenado fromApi(String? value) {
    for (final EstadoLlenado e in EstadoLlenado.values) {
      if (e.name == value) {
        return e;
      }
    }
    return EstadoLlenado.vacio;
  }

  /// Clasifica un porcentaje de llenado igual que el backend
  /// (`IoTTelemetryProcessorService`): 0–10 vacío, 11–40 bajo, 41–70 medio,
  /// 71–89 alto y 90–100 lleno.
  static EstadoLlenado fromPorcentaje(int porcentaje) {
    final p = porcentaje.clamp(0, 100);
    if (p <= 10) {
      return EstadoLlenado.vacio;
    }
    if (p <= 40) {
      return EstadoLlenado.bajo;
    }
    if (p <= 70) {
      return EstadoLlenado.medio;
    }
    if (p <= 89) {
      return EstadoLlenado.alto;
    }
    return EstadoLlenado.lleno;
  }

  /// Porcentaje de llenado calculado a partir de la distancia medida por el
  /// sensor ultrasónico HC-SR04 y la altura del contenedor.
  static int porcentajeDesdeDistancia({
    required double distanciaCm,
    required double alturaContenedorCm,
  }) {
    if (alturaContenedorCm <= 0) {
      return 0;
    }
    final p = (alturaContenedorCm - distanciaCm) / alturaContenedorCm * 100;
    return p.clamp(0, 100).round();
  }
}
