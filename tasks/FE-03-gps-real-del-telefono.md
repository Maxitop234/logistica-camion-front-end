# FE-03 · Transmisión GPS real desde el teléfono del chofer

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Maximiliano |
| Depende de | BE-07 (`/gps/ping`), BE-08 (`X-Device-Id`), BE-11 (ruta en curso) |
| Origen | SLA GPS ≤ 30 s; ADR-0004 del back-end; reemplazar el GPS simulado |

## Objetivo
Mientras la ruta está en curso, la app envía la posición real del teléfono cada 10–15 s, también con la pantalla apagada, y guarda las posiciones sin señal para enviarlas después.

## Alcance
- Incluye: `geolocator` real, permisos y explicación previa, servicio en primer plano en Android, modos en segundo plano en iOS, cola Drift `PendingGpsPings`, `X-Device-Id`, datos de diagnóstico (batería, versión, plataforma, permiso) y `nivel_observado` en la recolección (para KPI-04).
- No incluye: pantallas de administración (FE-07).

## Pasos sugeridos
1. **Android** (`android/app/src/main/AndroidManifest.xml`): `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE` y `FOREGROUND_SERVICE_LOCATION`. Usar `AndroidSettings` de `geolocator` con `foregroundNotificationConfig` ("EcoRuta está registrando tu ruta").
2. **iOS** (`ios/Runner/Info.plist`): `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription` y `UIBackgroundModes` → `location`.
3. Pantalla previa al permiso con el texto de privacidad (solo durante la ruta; ver `docs/SECURITY.md`).
4. Reescribir `LocationBroadcasterNotifier`: `Geolocator.getPositionStream` con filtro de distancia o tiempo, envío cada `GPS_INTERVALO_SEGUNDOS`; se inicia al `iniciar` la ruta y se detiene al `finalizar`, al cerrar sesión o si se revoca el permiso.
5. Cola Drift `PendingGpsPings` (migración de esquema) y envío en lotes de hasta 100 a `POST /gps/ping`.
6. `X-Device-Id`: un UUID generado una vez y guardado (`device_id`), enviado en `/gps/*` y en las rutas del chofer.
7. En la recolección, pedir el **nivel observado** (vacío a lleno), **obligatorio**, con un selector de un toque, y agregarlo al outbox (migración) y a `sincronizar-lote`. Es el dato que mide cuántas visitas por calendario eran innecesarias (KPI-04, ADR-0013 del back-end).
8. Indicador visible "Transmitiendo ubicación · último envío hace N s".

## Criterios de aceptación
- [ ] En un teléfono Android real con APK release, la posición aparece en el panel de staging en ≤ 30 s, también con la pantalla bloqueada durante 5 min.
- [ ] En modo avión durante 3 min, los pings se acumulan y se envían al reconectar, sin pérdidas.
- [ ] Al finalizar la ruta, el teléfono deja de enviar (verificado en `/gps/dispositivos` o en los logs).
- [ ] Sin permiso de ubicación, la app lo explica y no intenta enviar.
- [ ] La migración de Drift tiene una prueba desde la versión anterior.

## Archivos probables
`lib/features/driver/application/location_broadcaster_notifier.dart`, `lib/features/driver/data/gps_repository.dart`, `lib/core/database/app_database.dart`, `lib/core/api/api_client.dart` (cabecera), `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `lib/features/driver/presentation/*`, `test/core/app_database_test.dart`, `test/features/driver/*`.
