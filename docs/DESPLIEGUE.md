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

**Firma (una sola vez).** El keystore y sus contraseñas viven fuera del repositorio, en `~/.ecoruta/` (`ecoruta-release.jks` y `key.properties`, permisos 600). `android/key.properties` (ignorado por git) solo indica dónde está ese archivo; ver `android/key.properties.example`. Sin ellos el release **no compila**. Respaldar ambos archivos: sin la misma llave Android no permite actualizar la app instalada.

**Compilar.** Copiar `scripts/apk.env.example` a `scripts/apk.env` (ignorado por git) y ejecutar `scripts/compilar-apk.sh`. Deja `build/apk/ecoruta-chofer-X.Y.Z.apk` (arquitecturas ARM) y los símbolos de la ofuscación en `~/.ecoruta/simbolos/X.Y.Z+N/`, necesarios para leer una traza de esa versión (`flutter symbolize -i traza.txt -d <símbolos>/app.android-arm64.symbols`).

**Nueva versión.** Subir `version:` en `pubspec.yaml`: el nombre `X.Y.Z` (lo compara el aviso de la app) y el número tras `+` (`versionCode`, siempre mayor que el anterior; nunca se repite). Ejemplo: `1.0.0+1` → `1.0.1+2`. El `applicationId` es `cl.ecoruta.temuco` y no debe cambiar.

**Respaldos.** El manifiesto fija `allowBackup=false` y las reglas `res/xml/backup_rules.xml` y `data_extraction_rules.xml` excluyen todo: el token de sesión (almacenamiento seguro) y su llave no se copian a respaldos ni a otro teléfono. Tras restaurar o clonar el teléfono, la app pide iniciar sesión de nuevo.

**Publicar.** Escribir las notas en `scripts/notas-version.md` (ignorado por git) y ejecutar `scripts/publicar-apk.sh`: crea el release `vX.Y.Z` en el repositorio público `nelsonpt-sys/ecoruta-releases`, que solo contiene instaladores. La app del chofer lo consulta al abrirse (máximo una vez al día) y ofrece la descarga.

**Instalar.** Abrir en el celular el enlace del APK y permitir al navegador «instalar apps desconocidas» cuando Android lo pida.
