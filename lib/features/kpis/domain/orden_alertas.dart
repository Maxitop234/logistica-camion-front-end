/// Orden de las alertas del panel: función pura, sin Flutter ni red.
library;

import 'alerta_kpi.dart';

/// Una sección del panel con sus alertas ya ordenadas.
class SeccionAlertas {
  const SeccionAlertas(this.categoria, this.alertas);

  final CategoriaAlerta categoria;
  final List<AlertaKpi> alertas;

  int get total => alertas.length;

  int get altas =>
      alertas.where((AlertaKpi a) => a.severidad == Severidad.alta).length;

  int get medias =>
      alertas.where((AlertaKpi a) => a.severidad == Severidad.media).length;
}

/// Agrupa [alertas] por sección (omite las vacías) y ordena:
///
/// 1. las secciones con alertas de prioridad alta primero, por proporción de
///    altas sobre el total (3 de 3 antes que 4 de 10); empate: más altas;
///    empate: más alertas en total;
/// 2. las secciones sin altas al final, por cantidad de medias (y luego por
///    total);
/// 3. dentro de cada sección: alta antes que media antes que informativa; con
///    la misma prioridad, mayor `gravedad` primero y, si empatan, por título.
///
/// El resultado no depende del orden de entrada.
List<SeccionAlertas> ordenarSecciones(Iterable<AlertaKpi> alertas) {
  final secciones = <SeccionAlertas>[
    for (final CategoriaAlerta c in CategoriaAlerta.values)
      if (alertas.any((AlertaKpi a) => a.tipo.categoria == c))
        SeccionAlertas(
          c,
          ordenarAlertas(<AlertaKpi>[
            for (final AlertaKpi a in alertas)
              if (a.tipo.categoria == c) a,
          ]),
        ),
  ];
  secciones.sort(_compararSecciones);
  return secciones;
}

/// Orden de las alertas dentro de una sección (ver [ordenarSecciones]).
List<AlertaKpi> ordenarAlertas(Iterable<AlertaKpi> alertas) =>
    <AlertaKpi>[...alertas]..sort(_compararAlertas);

int _compararSecciones(SeccionAlertas a, SeccionAlertas b) {
  final aTieneAltas = a.altas > 0;
  final bTieneAltas = b.altas > 0;
  if (aTieneAltas != bTieneAltas) {
    return aTieneAltas ? -1 : 1;
  }
  if (aTieneAltas) {
    // altas/total de mayor a menor, comparado sin decimales.
    final proporcion = (b.altas * a.total).compareTo(a.altas * b.total);
    if (proporcion != 0) {
      return proporcion;
    }
    final porAltas = b.altas.compareTo(a.altas);
    if (porAltas != 0) {
      return porAltas;
    }
  } else {
    final porMedias = b.medias.compareTo(a.medias);
    if (porMedias != 0) {
      return porMedias;
    }
  }
  final porTotal = b.total.compareTo(a.total);
  return porTotal != 0
      ? porTotal
      : a.categoria.index.compareTo(b.categoria.index);
}

int _compararAlertas(AlertaKpi a, AlertaKpi b) {
  final porSeveridad = a.severidad.index.compareTo(b.severidad.index);
  if (porSeveridad != 0) {
    return porSeveridad;
  }
  final porGravedad = b.gravedad.compareTo(a.gravedad);
  if (porGravedad != 0) {
    return porGravedad;
  }
  final porTitulo = a.titulo.compareTo(b.titulo);
  return porTitulo != 0 ? porTitulo : a.id.compareTo(b.id);
}
