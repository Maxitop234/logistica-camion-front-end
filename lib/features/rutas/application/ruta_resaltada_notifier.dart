import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Id de la ruta recién generada, resaltada unos segundos en el listado.
final rutaResaltadaProvider = NotifierProvider<RutaResaltadaNotifier, int?>(
  RutaResaltadaNotifier.new,
);

class RutaResaltadaNotifier extends Notifier<int?> {
  static const Duration duracion = Duration(seconds: 6);

  Timer? _apagar;

  @override
  int? build() {
    ref.onDispose(() => _apagar?.cancel());
    return null;
  }

  /// Resalta [rutaId] y lo apaga solo pasada la [duracion].
  void resaltar(int rutaId) {
    _apagar?.cancel();
    state = rutaId;
    _apagar = Timer(duracion, () => state = null);
  }
}
