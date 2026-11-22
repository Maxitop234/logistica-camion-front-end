/// Zona horaria de la operación: `America/Santiago`.
///
/// El backend guarda todo en UTC; el "día de negocio" (hoy, rutas del día,
/// filtros de fecha, KPI diarios) es el de Chile, no el del dispositivo ni el
/// de UTC. Entre las 21:00 y las 23:59 de Chile ya es el día siguiente en UTC.
///
/// Reglas vigentes: UTC-4 en invierno y UTC-3 en verano; el horario de verano
/// empieza el primer sábado de septiembre a las 24:00 y termina el primer
/// sábado de abril a las 24:00 (hora local). Sin paquetes externos.
library;

/// Primer domingo en o después del día 2 del [mes] (el domingo que sigue al
/// primer sábado del mes) a la [horaUtc] UTC.
DateTime _domingoTrasPrimerSabado(int anio, int mes, int horaUtc) {
  var dia = DateTime.utc(anio, mes, 2);
  while (dia.weekday != DateTime.sunday) {
    dia = dia.add(const Duration(days: 1));
  }
  return DateTime.utc(anio, mes, dia.day, horaUtc);
}

/// Desfase en horas de Santiago respecto de UTC en el instante [utc].
int desfaseSantiagoHoras(DateTime utc) {
  final instante = utc.toUtc();
  final inicioVerano = _domingoTrasPrimerSabado(instante.year, 9, 4);
  final finVerano = _domingoTrasPrimerSabado(instante.year, 4, 3);
  final enVerano =
      !instante.isBefore(inicioVerano) || instante.isBefore(finVerano);
  return enVerano ? -3 : -4;
}

/// La hora de reloj de Santiago en [instante], como un `DateTime` (marcado
/// como UTC solo para que no se reinterprete: sus campos son la hora chilena).
DateTime aHoraSantiago(DateTime instante) {
  final utc = instante.toUtc();
  return utc.add(Duration(hours: desfaseSantiagoHoras(utc)));
}

/// Día de negocio de [ahora] (por defecto, el instante actual): la fecha
/// civil en Santiago, a las 00:00 sin zona (`DateTime(a, m, d)`).
DateTime hoyNegocio([DateTime? ahora]) {
  final h = aHoraSantiago(ahora ?? DateTime.now());
  return DateTime(h.year, h.month, h.day);
}
