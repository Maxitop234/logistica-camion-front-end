// Worker web de Drift. Se compila a `web/drift_worker.js` con:
//   dart compile js -O4 tool/drift_worker.dart -o web/drift_worker.js
// Recompilar al actualizar `drift` o `sqlite3`, y reemplazar `web/sqlite3.wasm`
// por el de la MISMA versión de `sqlite3` que figura en pubspec.lock
// (https://github.com/simolus3/sqlite3.dart/releases). Si no coinciden, la
// base falla al abrir con "LinkError: WebAssembly.instantiate()".
import 'package:drift/wasm.dart';

void main() => WasmDatabase.workerMainForOpen();
