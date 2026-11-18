import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

/// Qué se lista bajo el mapa de flota.
enum ListaMapa {
  camiones('Camiones'),
  contenedores('Contenedores');

  const ListaMapa(this.etiqueta);

  final String etiqueta;
}

/// Clave en SharedPreferences (preferencia de cada usuario en su equipo).
const String listaMapaKey = 'mapa_lista';

final listaMapaProvider = NotifierProvider<ListaMapaNotifier, ListaMapa>(
  ListaMapaNotifier.new,
);

class ListaMapaNotifier extends Notifier<ListaMapa> {
  @override
  ListaMapa build() {
    final guardada = ref
        .watch(sharedPreferencesProvider)
        .getString(listaMapaKey);
    return ListaMapa.values.firstWhere(
      (ListaMapa l) => l.name == guardada,
      orElse: () => ListaMapa.camiones,
    );
  }

  void elegir(ListaMapa lista) {
    state = lista;
    unawaited(
      ref.read(sharedPreferencesProvider).setString(listaMapaKey, lista.name),
    );
  }
}
