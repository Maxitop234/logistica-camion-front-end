# Despliegue de la demo: panel web y APK

Guía completa (Neon, Render, Netlify) en `../logistica-camion-back-end/docs/DESPLIEGUE_DEMO.md`. Aquí solo lo propio del cliente.

`API_BASE_URL` y `APP_DEMO_MODE` se pasan siempre por `--dart-define` (ver `lib/core/config/app_config.dart`); no hay URLs en el código.

## Mapas: área y proveedor de teselas

Toda la configuración de mapas vive en `lib/core/config/mapa_config.dart` (límites y zoom) y `lib/core/widgets/capa_teselas.dart` (capa común a todos los mapas). Se ajusta con `--dart-define`; los valores por defecto sirven para la demo:

| Variable | Por defecto | Para qué |
|---|---|---|
| `MAP_TILES_URL` | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` | Plantilla de teselas |
| `MAP_TILES_URL_DARK` | vacío | Teselas del tema oscuro; vacío = las mismas con filtro oscuro |
| `MAP_ATTRIBUTION` | `© OpenStreetMap contributors` | Atribución visible en el mapa |
| `MAP_USER_AGENT_PACKAGE` | `cl.terranova.ecoruta` | Identificador de la app ante el servidor de teselas |
| `MAP_BOUNDS` | `-38.84,-72.85,-38.67,-72.47` | Área navegable `sur,oeste,norte,este` (Temuco, Padre Las Casas, Labranza, planta y accesos) |
| `MAP_MIN_ZOOM` | `11` | Zoom mínimo (no permite alejarse a ver todo el país) |

**Producción:** los servidores públicos de OpenStreetMap son solo para pruebas y demostración, con uso limitado y sin garantías ([política de uso de teselas de la OSM Foundation](https://operations.osmfoundation.org/policies/tiles/)). La empresa debe contratar un proveedor de teselas con su propia cuenta (o alojar las suyas), y pasar su URL, su atribución y su identificador con los `--dart-define` anteriores. Las claves de API del proveedor no deben quedar en el repositorio.

**Caché de teselas:** `flutter_map` 8 incluye un caché en disco propio (`BuiltInMapCachingProvider`) que ya usa la app en Android, iOS y Linux; en web lo gestiona el navegador. Un caché más avanzado (p. ej. `flutter_map_cache`) exigiría un paquete nuevo: no se agregó, queda anotado como mejora posible.

## Panel web

```bash
flutter build web --release --dart-define=API_BASE_URL=https://<servicio>.onrender.com --dart-define=APP_DEMO_MODE=true
```

Para compilar y publicar en un sitio propio de Netlify: copiar `scripts/publicar-web.env.example` a `scripts/publicar-web.env` (ignorado por git), iniciar sesión una vez (`npx netlify-cli@27 login`, requiere Node ≥ 22.13) y ejecutar `scripts/publicar-web.sh` (`--borrador` sube una vista previa). Usa `netlify deploy --no-build --dir=… --site=… --prod`.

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
