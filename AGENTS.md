# AGENTS.md — EcoRuta Temuco · Cliente Flutter (panel web + app del chofer)

Instrucciones para agentes de IA (Claude Code, OpenCode, Antigravity, etc.) que trabajen en este repositorio.

## ⚠️ Regla: sin atribución a la IA

- Claude Code puede hacer commits y push a `main` sin esperar que Nelson lo pida cada vez, con una condición obligatoria: **ningún commit puede tener atribución a una IA**. Antes de cada push se verifica que el mensaje no tenga `Co-Authored-By`, `Generated with…`, `Claude-Session`, menciones a Claude, Anthropic ni a ninguna IA, ni emojis de robot; que autor y committer sean el usuario de git de Nelson (`git config user.name` y `user.email`); y se comprueba con `git log -1 --format=full` tras cada commit. Si algo tiene atribución, se corrige con `git commit --amend` antes del push. Los archivos se agregan por nombre (nunca `git add -A` ni `git add .`) y nunca se versionan claves, tokens ni contraseñas.
- **Nunca** debe haber atribución a la IA en nada: ni `Co-Authored-By`, ni "Generated with", ni menciones a Claude, Anthropic o la IA en commits, mensajes, ramas, etiquetas, releases, notas de versión, README, código, comentarios ni documentos.
- Antes de **cada** commit y **cada** push se verifica que se cumpla y que el autor sea el usuario de git de Nelson. Si algo no cumple, detenerse y avisar.
- Los hooks de `scripts/git-hooks/` lo hacen cumplir (instalar con `scripts/instalar-hooks.sh`).

## 1. Contexto en 30 segundos

- **Qué es:** la app Flutter de EcoRuta Temuco para Somos Terranova (recolección de reciclaje en Temuco y Padre Las Casas). Una sola base de código con dos roles:
  - **`administrador`** → panel responsivo (web de escritorio y móvil): flota en vivo, puntos, sensores, rutas, choferes y licencias, administración de GPS, comunicaciones, KPI;
  - **`chofer`** → app Android/iOS: ruta del día, transmisión GPS, registro de recolecciones offline-first.
- **API:** Laravel REST en el repo hermano `../logistica-camion-back-end` (`/api/v1`, token Bearer de Sanctum).
- **Stack:** Flutter (Dart ≥ 3.13, análisis estricto) · Riverpod 3 · Drift · SharedPreferences · flutter_secure_storage (token) · http · `flutter_map` + OpenStreetMap (FE-01) · geolocator (FE-03).
- **Plazo:** entrega final el 11-12-2026, con una demo del sistema funcionando. **Regla de oro: nada de datos simulados en la demo.**

## 2. Fuentes de verdad

| Necesitas saber… | Lee |
|---|---|
| Qué hacer y en qué orden | `tasks/README.md` (tareas FE) y el índice general `../logistica-camion-back-end/tasks/README.md` |
| Contrato de cada endpoint (campos, códigos) | `../logistica-camion-back-end/docs/API.md` (**fuente de verdad**); resumen del cliente en `docs/API.md` |
| Rutas y controladores reales del back-end | `../logistica-camion-back-end/routes/api.php`, `app/Http/Resources/`, `app/Http/Requests/` |
| Capas, providers, offline | `docs/ARCHITECTURE.md` |
| Modelos de dominio, Drift, preferencias | `docs/DATA_MODEL.md` |
| Diseño visual (paleta, componentes, zoom, contraste) | `docs/diseno.md` |
| Decisiones vigentes | `docs/ADR/` (solo las `Aceptada` son obligatorias) |

Si el código del back-end contradice `docs/API.md`, manda el código: avisa en la tarea BE correspondiente y no "adivines" campos.

## 3. Flujo de trabajo para una tarea

1. Elige **una** tarea `FE-xx` cuyas dependencias estén `Hecha`, incluidas las `BE-xx` (estado en el índice general del back-end).
2. Lee la tarea, los ADR que cita, `docs/diseno.md` si hay UI y el contrato de la API.
3. Marca la tarea `En progreso` en `tasks/README.md`, en la ficha y en el índice general del back-end (solo esa fila).
4. Implementa siguiendo la estructura `lib/features/<feature>/{domain,data,application,presentation}`.
5. Agrega o actualiza pruebas: dominio (parseo JSON), repositorio (`MockClient`) y widgets, con `test/support/pump_app.dart` y el harness visual en celular (360 px) y escritorio.
6. Ejecuta `dart format lib/ test/`, `flutter analyze` (0 problemas) y las pruebas afectadas.
7. Actualiza `docs/` si cambiaron endpoints consumidos, modelos o decisiones, y marca la tarea `Hecha` solo si se cumplen todos sus criterios.

## 4. Reglas del dominio (no negociables)

- **Sin datos simulados ni de ejemplo en producción.** No crees generadores de datos falsos, fallbacks a datos de ejemplo ni "modos demo". Si la API falla o el endpoint no existe, muestra un estado de error o vacío con `ErrorRetry` ([ADR-0006](docs/ADR/0006-sin-datos-simulados-en-la-app.md)). Los datos de prueba viven solo en `test/`.
- **Estados de llenado:** `vacio`, `bajo`, `medio`, `alto`, `lleno` (`lib/features/rutas/domain/estado_llenado.dart`). Solo `alto` y `lleno` están "listos"; el filtrado lo hace la API. Hay cientos de puntos y solo dos sensores en el piloto: un punto sin estado vigente (`estado_vigente: false` o `estado_llenado: null`) se muestra como **"sin medición"**, nunca como vacío ([ADR-0013 del back-end](../logistica-camion-back-end/docs/ADR/0013-estado-de-puntos-sin-sensor.md)).
- **Offline-first del chofer ([ADR-0004](docs/ADR/0004-drift-para-cache-y-outbox-offline.md)):** cada recolección se escribe primero en el outbox de Drift con un `sync_uuid` (UUID v4) y la hora local; la UI se actualiza de forma optimista; `SyncOutboxService` envía lotes a `POST /rutas/{id}/sincronizar-lote` y conserva lo pendiente hasta recibir un 2xx.
- **GPS proporcional:** la app solo transmite la ubicación con una ruta `en_curso` y se detiene al finalizarla o al cerrar sesión. Pide el permiso con una explicación previa.
- **Tiempo real por polling:** 10–15 s (`GET /gps/flota`, `POST /gps/ping`). Cancela siempre los timers con `ref.onDispose`.
- **Contrato del back-end (no inventar rutas):** `/auth/*`, `/camiones`, `/choferes`, `/choferes/{id}/licencia`, `/puntos`, `/sectores`, `/dispositivos`, `/gps/ping`, `/gps/flota`, `/gps/dispositivos`, `/rutas`, `/rutas/generar`, `/chofer/ruta-activa`, `/rutas/{id}/iniciar|sincronizar-lote|finalizar`, `/comunicaciones/consumo`, `/kpis/dashboard|metas|alertas|exportar`.
- **KPI = resultado contra meta**: muestra siempre el valor, la meta y si cumple; nunca un promedio suelto presentado como KPI ([ADR-0009 del back-end](../logistica-camion-back-end/docs/ADR/0009-kpi-como-resultado-contra-meta.md)).

## 5. Convenciones de código

- Dominio en **español** (clases, campos, textos de UI); APIs de Flutter y Dart en inglés.
- Riverpod: `Notifier` y `AsyncNotifier` (no `StateNotifier` ni `ChangeNotifier`). Los repositorios se exponen con un `Provider` y reciben `ApiClient` (`apiClientProvider`).
- Modelos inmutables con `fromJson` explícito y tolerante (números como `num`, fechas ISO 8601 UTC → `toLocal()` al mostrar).
- UI: solo colores del tema (`Theme.of(context).colorScheme`, `context.eco`); ningún texto bajo 14 px ni objetivo táctil bajo 48 px; contraste ≥ 4.5:1 (`docs/diseno.md`).
- Pantallas del administrador dentro de `ResponsiveShellScaffold` (riel lateral ≥ 850 px, barra inferior en celular); usa `isWideLayout`, no `MediaQuery`.
- Configuración solo por `String.fromEnvironment` en `lib/core/config/app_config.dart`; nada de URLs ni claves en el código.
- Commits en español con Conventional Commits, siguiendo `git log`: `feat(frontend): …`, `test(frontend): …`, `docs(frontend): …`. Sin coautorías de IA.

## 6. Comandos

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test test/features/rutas/rutas_section_test.dart
dart format lib/ test/
flutter run -d chrome --dart-define-from-file=.env
```

## 7. Límites

- **No edites** `../logistica-camion-back-end` (solo lectura; `opencode.json` lo hace cumplir). Si falta un endpoint, la tarea queda `Bloqueada` por la `BE-xx` correspondiente.
- No agregues paquetes a `pubspec.yaml` salvo los que nombra la tarea (p. ej. `flutter_map`, `latlong2` en FE-01; `flutter_secure_storage` en FE-12) o con aprobación.
- No leas ni escribas `.env`; usa `.env.example` como referencia.
- Fuera de alcance: facturación, predicción con IA, módulos de RR. HH. o de mantención mecánica.
