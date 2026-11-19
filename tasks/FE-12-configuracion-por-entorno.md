# FE-12 · Configuración por entorno, red y builds de demo

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Maximiliano |
| Depende de | BE-16 (URL de staging) |
| Origen | ADR-0008; `docs/SECURITY.md` §1 y §2 |

## Objetivo
Builds de web y APK release apuntando a staging por HTTPS, con almacenamiento seguro del token, timeouts y el entorno visible, listos para pruebas en terreno y para la demo final.

## Pasos sugeridos
1. `AppConfig`: agregar `osmTileUrl`, `osmUserAgentPackage`, `flotaPollingSegundos`, `gpsIntervaloSegundos` y `entorno` (ver `.env.example`).
2. `AndroidManifest.xml` principal: permiso `INTERNET` (hoy solo existe en debug y profile).
3. `ApiClient`: timeout configurable (p. ej. 15 s) con un mensaje claro ("El servidor no respondió").
4. Token en `flutter_secure_storage` en Android/iOS (en web se mantiene SharedPreferences), con migración transparente de la sesión existente.
5. Al cerrar sesión, borrar `CachedRoutes`; si hay recolecciones pendientes, advertir antes.
6. Mostrar el entorno y la URL de la API en Configuración.
7. Documentar en el README cómo generar `build/web` y el APK de staging, y cómo instalarlo en los teléfonos de los choferes.
8. Revisar `.claude/launch.json` del directorio padre (sirve `build/web` en el puerto 8090) para la verificación local.

## Criterios de aceptación
- [ ] El APK release instalado en un teléfono real inicia sesión contra staging por HTTPS.
- [ ] El panel web compilado contra staging funciona desde otro equipo.
- [ ] El token ya no está en SharedPreferences en Android (verificado en una prueba o inspección).
- [ ] Con el servidor caído, la app muestra el error en ≤ 15 s.

## Archivos probables
`lib/core/config/app_config.dart`, `lib/core/api/api_client.dart`, `lib/features/auth/application/auth_notifier.dart`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`, `README.md`, `lib/features/settings/presentation/settings_screen.dart`.
