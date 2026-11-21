# Despliegue de la demo: panel web y APK

Guía completa (Neon, Render, Netlify) en `../logistica-camion-back-end/docs/DESPLIEGUE_DEMO.md`. Aquí solo lo propio del cliente.

`API_BASE_URL` y `APP_DEMO_MODE` se pasan siempre por `--dart-define` (ver `lib/core/config/app_config.dart`); no hay URLs en el código.

## Panel web

```bash
flutter build web --release --dart-define=API_BASE_URL=https://<servicio>.onrender.com --dart-define=APP_DEMO_MODE=true
```

`web/_headers` (Cache-Control `no-cache` para `main.dart.js`, `flutter_bootstrap.js`, `version.json`) y `web/_redirects` (fallback SPA) se copian solos a `build/web`.

## APK release firmado

1. Crear el keystore **una sola vez**, fuera del repositorio, y respaldarlo (si se pierde, no se podrá actualizar la app instalada):
   `keytool -genkeypair -v -keystore ~/ecoruta-keys/ecoruta-release.jks -alias ecoruta -keyalg RSA -keysize 2048 -validity 10000`
2. Copiar `android/key.properties.example` a `android/key.properties` (ignorado por git) y completar ruta absoluta y claves.
3. Compilar (arm64 pesa ~30 MB; sin `--target-platform` el APK incluye todas las arquitecturas y pesa ~88 MB):
   `flutter build apk --release --target-platform android-arm64 --dart-define=API_BASE_URL=https://<servicio>.onrender.com --dart-define=APP_DEMO_MODE=true`
4. Resultado: `build/app/outputs/flutter-apk/app-release.apk`.

Sin `android/key.properties` el release se firma con la clave debug (solo pruebas).

**Subir el número de build:** en cada versión que se instale sobre otra, aumentar el número tras `+` en `version:` de `pubspec.yaml` (`1.0.0+1` → `1.0.0+2`). Android rechaza instalar un `versionCode` menor o igual al instalado. El `applicationId` es `cl.ecoruta.temuco` y no debe cambiar.
