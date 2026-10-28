# AGENTS.md — EcoRuta Temuco (Frontend: Flutter Mobile & Web)

## 1. Repository Scope & Sibling Backend Access
This repository contains the cross-platform **Flutter application** (Android, iOS, and Web) for **EcoRuta Temuco** (Terranova Trunkay).
- **Backend Sibling Repo:** The Laravel 13 REST API lives in `../logistica-camion-back-end`. When building API services or DTOs, read `../logistica-camion-back-end/routes/api.php` and `../logistica-camion-back-end/app/Http/` to match exact endpoint URLs and JSON payloads. Never edit files inside `../logistica-camion-back-end`.
- **Two User Roles in One Codebase:**
  1. **`administrador` (Web & Mobile Admin Portal):** Responsive dashboard for real-time fleet GPS tracking, daily route generation/supervision, truck status diagnostics, and KPI charts/exports.
  2. **`chofer` (Driver Mobile App):** Android/iOS field app for viewing assigned daily GPS routes, streaming live truck coordinates, and logging collected recycling points with offline-first persistence.

## 2. Tech Stack & Architectural Conventions
- **Framework:** Flutter (Dart 3.x) with strict typing enabled (`strict-casts`, `strict-inference`, `strict-raw-types`).
- **State Management:** `flutter_riverpod` (`Notifier`, `AsyncNotifier`, `@riverpod`). Avoid legacy `StateNotifier` or `ChangeNotifier`.
- **Local Offline Database:** `drift` + `drift_flutter` for caching assigned routes and queuing offline collection events.
- **Key-Value Storage:** `shared_preferences` strictly for lightweight flags (`driver_id`, `truck_id`, theme).
- **Maps & Location:** `google_maps_flutter` and `geolocator`. Default map center: Temuco / Padre Las Casas, Chile (`-38.7359, -72.5904`).

## 3. Build, Codegen, Lint & Test Commands
Always run `flutter analyze` and single-file tests after editing code.
- **Install Packages:** `flutter pub get`
- **Code Generation (Drift / Riverpod):** `dart run build_runner build --delete-conflicting-outputs`
- **Static Analysis & Typecheck:** `flutter analyze`
- **Run Single Test:** `flutter test test/path/to/file_test.dart`
- **Format Code:** `dart format lib/ test/`

## 4. Core Domain & SLA Rules
1. **Recycling Point Fill States:**
   - Valid states: `bajo`, `medio`, `alto`, `lleno`, `vacio`.
   - Routes generated for drivers only contain `alto` and `lleno` points (`bajo` and `medio` are excluded by the backend).
2. **Offline-First Outbox Pattern (`chofer` App):**
   - Drivers operate in sectors of Temuco with intermittent cellular signal.
   - When a driver marks a point as collected (`vacio`), write immediately to a local **Drift** `pending_collections` table with a client-generated UUID v4 (`uuid` package) and the exact local timestamp (`collected_at`).
   - Update Riverpod state optimistically so the UI never blocks on network spinners.
   - A background sync service must flush `pending_collections` to `POST /api/v1/routes/{route}/collect` when connectivity returns.
3. **REST Polling for Real-Time GPS (<= 30s Latency SLA):**
   - **Chofer App:** Push live GPS coordinates (`geolocator`) to `POST /api/v1/trucks/{truck}/location` every **12–15 seconds** while an active route is running.
   - **Administrador View:** Poll `GET /api/v1/trucks/locations` every **10–15 seconds** via a Riverpod timer/stream provider. Always dispose of timers using `ref.onDispose` when the map view unmounts.
4. **UI, Branding & Responsiveness (`NON-REQ-03`, `ADM-05`):**
   - Use Terranova Trunkay institutional eco/recycling brand colors in `ThemeData`.
   - Admin screens MUST use `LayoutBuilder` / responsive breakpoints so administrators get an optimal layout on both desktop web browsers and mobile phones.
   - KPI views (`ADM-04`, `ADM-06`) must display visual charts for `KPI-01` through `KPI-06` and provide a report export action.

## 5. Out-of-Scope Guardrails (DO NOT BUILD)
- No billing, invoicing, or client payment screens.
- No AI/ML demand prediction screens.
- No mechanical vehicle maintenance or HR modules.
