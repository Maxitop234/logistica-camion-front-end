import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Opción seleccionable para un atributo del avatar del chofer.
@immutable
class AvatarOpcion {
  const AvatarOpcion({required this.id, required this.etiqueta, this.colorHex});

  final String id;
  final String etiqueta;
  final int? colorHex;
}

/// Peinados permitidos por el backend (estilos masculinos y femeninos).
const List<AvatarOpcion> avatarPeinados = <AvatarOpcion>[
  AvatarOpcion(id: 'corto', etiqueta: 'Corto'),
  AvatarOpcion(id: 'largo', etiqueta: 'Largo'),
  AvatarOpcion(id: 'ondas', etiqueta: 'Ondas'),
  AvatarOpcion(id: 'mono', etiqueta: 'Moño'),
  AvatarOpcion(id: 'rizado', etiqueta: 'Rizado'),
  AvatarOpcion(id: 'rapado', etiqueta: 'Rapado'),
];

/// Colores de pelo permitidos por el backend.
const List<AvatarOpcion> avatarColoresPelo = <AvatarOpcion>[
  AvatarOpcion(id: 'negro', etiqueta: 'Negro', colorHex: 0xFF1F1D20),
  AvatarOpcion(id: 'castano', etiqueta: 'Castaño', colorHex: 0xFF5A3825),
  AvatarOpcion(id: 'rubio', etiqueta: 'Rubio', colorHex: 0xFFC99E4E),
  AvatarOpcion(id: 'pelirrojo', etiqueta: 'Pelirrojo', colorHex: 0xFFA64228),
  AvatarOpcion(id: 'canoso', etiqueta: 'Canoso', colorHex: 0xFFB7BDC2),
];

/// Tonos de piel permitidos por el backend.
const List<AvatarOpcion> avatarTonosPiel = <AvatarOpcion>[
  AvatarOpcion(id: 'claro', etiqueta: 'Claro', colorHex: 0xFFF5D5BE),
  AvatarOpcion(
    id: 'medio_claro',
    etiqueta: 'Medio claro',
    colorHex: 0xFFE6B997,
  ),
  AvatarOpcion(id: 'medio', etiqueta: 'Medio', colorHex: 0xFFCC936B),
  AvatarOpcion(id: 'moreno', etiqueta: 'Moreno', colorHex: 0xFFA46B47),
  AvatarOpcion(id: 'oscuro', etiqueta: 'Oscuro', colorHex: 0xFF6E452C),
];

/// Configuración visual del avatar vectorial del chofer.
@immutable
class AvatarConfig {
  const AvatarConfig({
    required this.peinado,
    required this.colorPelo,
    required this.tonoPiel,
    required this.lentes,
  });

  /// Preset limpio por defecto cuando el chofer aún no personaliza su avatar.
  static const AvatarConfig predeterminado = AvatarConfig(
    peinado: 'corto',
    colorPelo: 'castano',
    tonoPiel: 'medio_claro',
    lentes: false,
  );

  factory AvatarConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return predeterminado;
    }
    final peinadoRaw = json['peinado'];
    final colorPeloRaw = json['color_pelo'];
    final tonoPielRaw = json['tono_piel'];
    final lentesRaw = json['lentes'];

    return AvatarConfig(
      peinado: _esValido(peinadoRaw, avatarPeinados)
          ? peinadoRaw as String
          : predeterminado.peinado,
      colorPelo: _esValido(colorPeloRaw, avatarColoresPelo)
          ? colorPeloRaw as String
          : predeterminado.colorPelo,
      tonoPiel: _esValido(tonoPielRaw, avatarTonosPiel)
          ? tonoPielRaw as String
          : predeterminado.tonoPiel,
      lentes: lentesRaw is bool ? lentesRaw : predeterminado.lentes,
    );
  }

  /// Decodifica una configuración guardada en SharedPreferences.
  factory AvatarConfig.fromEncoded(String? raw) {
    if (raw == null || raw.isEmpty) {
      return predeterminado;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AvatarConfig.fromJson(decoded);
      }
    } on FormatException {
      return predeterminado;
    }
    return predeterminado;
  }

  final String peinado;
  final String colorPelo;
  final String tonoPiel;
  final bool lentes;

  Map<String, Object?> toJson() => <String, Object?>{
    'peinado': peinado,
    'color_pelo': colorPelo,
    'tono_piel': tonoPiel,
    'lentes': lentes,
  };

  String toEncoded() => jsonEncode(toJson());

  AvatarConfig copyWith({
    String? peinado,
    String? colorPelo,
    String? tonoPiel,
    bool? lentes,
  }) => AvatarConfig(
    peinado: peinado ?? this.peinado,
    colorPelo: colorPelo ?? this.colorPelo,
    tonoPiel: tonoPiel ?? this.tonoPiel,
    lentes: lentes ?? this.lentes,
  );

  @override
  bool operator ==(Object other) =>
      other is AvatarConfig &&
      other.peinado == peinado &&
      other.colorPelo == colorPelo &&
      other.tonoPiel == tonoPiel &&
      other.lentes == lentes;

  @override
  int get hashCode => Object.hash(peinado, colorPelo, tonoPiel, lentes);

  static bool _esValido(Object? valor, List<AvatarOpcion> opciones) {
    if (valor is! String) {
      return false;
    }
    for (final AvatarOpcion op in opciones) {
      if (op.id == valor) {
        return true;
      }
    }
    return false;
  }
}
