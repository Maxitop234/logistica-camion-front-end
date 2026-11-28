import 'package:flutter/material.dart';

/// Colores para distinguir choferes y sus rutas en el mapa. Evitan el verde,
/// naranja y rojo de los niveles de llenado; texto blanco con contraste ≥ 4.5.
/// Nunca van solos: cada marcador lleva además el número del chofer.
const List<Color> coloresDeChofer = <Color>[
  Color(0xFF283593), // índigo
  Color(0xFF6A1B9A), // morado
  Color(0xFF006064), // petróleo
  Color(0xFFAD1457), // frambuesa
  Color(0xFF4E342E), // café
  Color(0xFF01579B), // azul
  Color(0xFF37474F), // gris azulado
  Color(0xFF880E4F), // vino
];

Color colorDeChofer(int indice) =>
    coloresDeChofer[indice % coloresDeChofer.length];
