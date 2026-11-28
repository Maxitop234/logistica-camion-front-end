/// Vista previa de una importación (`/importaciones/{tipo}/analizar`).
class CampoImportable {
  const CampoImportable({
    required this.clave,
    required this.etiqueta,
    required this.obligatorio,
    this.columna,
  });

  final String clave;
  final String etiqueta;
  final bool obligatorio;
  final int? columna;
}

class FilaImportada {
  const FilaImportada({
    required this.linea,
    required this.estado,
    required this.titulo,
    required this.mensajes,
  });

  final int linea;

  /// `valida`, `sin_ubicacion`, `duplicada` o `error`.
  final String estado;
  final String titulo;
  final List<String> mensajes;
}

class AnalisisImportacion {
  const AnalisisImportacion({
    required this.columnas,
    required this.campos,
    required this.filas,
    required this.validas,
    required this.sinUbicacion,
    required this.duplicadas,
    required this.errores,
    required this.sectoresNuevos,
  });

  factory AnalisisImportacion.fromJson(Map<String, dynamic> json) {
    final resumen = json['resumen'] as Map<String, dynamic>;
    return AnalisisImportacion(
      columnas: (json['columnas'] as List<dynamic>).cast<String>(),
      campos: <CampoImportable>[
        for (final Object? c in json['campos'] as List<dynamic>)
          if (c case final Map<String, dynamic> m)
            CampoImportable(
              clave: m['clave'] as String,
              etiqueta: m['etiqueta'] as String,
              obligatorio: m['obligatorio'] as bool? ?? false,
              columna: (m['columna'] as num?)?.toInt(),
            ),
      ],
      filas: <FilaImportada>[
        for (final Object? f in json['filas'] as List<dynamic>)
          if (f case final Map<String, dynamic> m)
            FilaImportada(
              linea: (m['linea'] as num).toInt(),
              estado: m['estado'] as String,
              titulo: _titulo(m['datos'] as Map<String, dynamic>),
              mensajes: (m['mensajes'] as List<dynamic>).cast<String>(),
            ),
      ],
      validas: (resumen['validas'] as num).toInt(),
      sinUbicacion: (resumen['sin_ubicacion'] as num).toInt(),
      duplicadas: (resumen['duplicadas'] as num).toInt(),
      errores: (resumen['errores'] as num).toInt(),
      sectoresNuevos:
          (json['sectores_nuevos'] as List<dynamic>? ?? const <dynamic>[])
              .cast<String>(),
    );
  }

  static String _titulo(Map<String, dynamic> d) => <Object?>[
    d['patente'] ?? d['nombre'],
    d['email'] ?? d['sector'] ?? d['marca'],
  ].whereType<String>().where((String s) => s.isNotEmpty).join(' · ');

  final List<String> columnas;
  final List<CampoImportable> campos;
  final List<FilaImportada> filas;
  final int validas;
  final int sinUbicacion;
  final int duplicadas;
  final int errores;
  final List<String> sectoresNuevos;

  /// Filas que se guardarán al confirmar.
  int get importables => validas + sinUbicacion;
}

class Credencial {
  const Credencial(this.nombre, this.email, this.password);

  final String nombre;
  final String email;
  final String password;
}

class ResultadoImportacion {
  const ResultadoImportacion({
    required this.creados,
    required this.sinUbicacion,
    required this.omitidos,
    required this.credenciales,
  });

  factory ResultadoImportacion.fromJson(Map<String, dynamic> json) =>
      ResultadoImportacion(
        creados: (json['creados'] as num).toInt(),
        sinUbicacion: (json['sin_ubicacion'] as num? ?? 0).toInt(),
        omitidos: (json['omitidos'] as num? ?? 0).toInt(),
        credenciales: <Credencial>[
          for (final Object? c
              in json['credenciales'] as List<dynamic>? ?? const <dynamic>[])
            if (c case final Map<String, dynamic> m)
              Credencial(
                m['nombre'] as String,
                m['email'] as String,
                m['password'] as String,
              ),
        ],
      );

  final int creados;
  final int sinUbicacion;
  final int omitidos;
  final List<Credencial> credenciales;
}

/// CSV de credenciales para Excel en español (BOM y `;`). Los textos que
/// parecen fórmulas se anteponen con `'`.
String csvCredenciales(List<Credencial> credenciales) {
  String celda(String v) {
    final texto = RegExp(r'^\s*[=+\-@]').hasMatch(v) ? "'$v" : v;
    return '"${texto.replaceAll('"', '""')}"';
  }

  return '﻿${<String>[
    'Nombre;Correo;Contraseña temporal',
    for (final Credencial c in credenciales) <String>[c.nombre, c.email, c.password].map(celda).join(';'),
  ].join('\r\n')}\r\n';
}
