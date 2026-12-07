# Seguridad del cliente Flutter

Los controles del servidor, las brechas conocidas de la API y el marco legal (Ley 19.628, Ley 21.719, art. 5° del Código del Trabajo) están en [`../../logistica-camion-back-end/docs/SECURITY.md`](../../logistica-camion-back-end/docs/SECURITY.md). Aquí va lo que depende de la app.

## 1. Sesión y token

| Tema | Estado actual | Riesgo | Acción |
|---|---|---|---|
| Almacenamiento del token | `flutter_secure_storage` 11.2.0 (clave `auth_token`): en Android, llave RSA-OAEP en el Keystore que envuelve una llave AES-GCM; en iOS, Keychain. Lo demás de la sesión (rol, correo, nombre, avatar, banderas) sigue en `SharedPreferences` (ver ADR-0009). Respaldos de Android desactivados (`allowBackup=false` más reglas de exclusión). Las versiones ≤ 1.2.0 lo guardaban en texto plano: se migra solo al abrir la 1.2.1, sin cerrar la sesión | Con el teléfono robado y bloqueado, extraer los archivos de la app ya no revela el token. En un teléfono con root o desbloqueado, un atacante puede usar la app misma | Hecho (2026-12-07) |
| Token en web (panel admin) | `flutter_secure_storage` en web cifra con WebCrypto AES-GCM, pero la llave AES se guarda junto al texto cifrado en `localStorage`: **es ofuscación, no protección** (no hay hardware). No defiende ante XSS ni ante quien lea el almacenamiento del navegador | Un script inyectado o alguien con el navegador abierto puede leer el token | Se mitiga con la duración de **12 horas** del token del administrador (`SESION_ADMIN_HORAS`), sin HTML ni scripts de terceros y revocación al cerrar sesión. Solo funciona en HTTPS o localhost |
| Expiración | Los tokens no expiran hoy (S-03 del back-end) | Un token robado sirve indefinidamente | BE-02 agrega la expiración; la app ya cierra sesión ante un 401 |
| Logout | Borra la sesión local y revoca el token en la API (si hay red) | — | — |
| Cuenta desactivada | La API responde 403 y revoca los tokens | — | Mostrar el mensaje y volver al login |

## 2. Comunicación

- **HTTPS obligatorio** fuera del entorno local. Android bloquea HTTP en claro por defecto (bien); no agregar `usesCleartextTraffic` en el manifiesto de release.
- La app consulta además `api.github.com` (último release publicado), sin autenticación ni token de sesión; solo ofrece enlaces de descarga del repositorio de versiones.
- El cliente HTTP debe tener timeout (FE-12) para no dejar la UI esperando en zonas con mala señal.

## 3. Ubicación y privacidad del chofer

- Pedir el permiso de ubicación **con una pantalla previa** que explique para qué se usa, cuándo se transmite (solo con la ruta en curso) y cuánto se conserva.
- Transmitir **solo** con la ruta `en_curso`: detener el stream de `geolocator` al finalizar la ruta, al cerrar sesión y al revocar el permiso.
- Mostrar en la app un indicador visible de "Transmitiendo ubicación".
- No guardar posiciones históricas en el teléfono más allá de la cola pendiente de envío.

## 4. Datos en el dispositivo

| Dato | Dónde | Medida |
|---|---|---|
| Ruta del día (direcciones de los puntos) | Drift `CachedRoutes` | Se reemplaza cada día y se borra al cerrar sesión (verificar en FE-12) |
| Recolecciones pendientes | Drift `PendingCollectionsOutbox` | Se borran al confirmarse; **no se borran al cerrar sesión con pendientes**: advertir antes |
| Documentos de licencia | No se guardan localmente | Se ven con URL firmadas temporales (BE-12) |
| Datos personales de choferes en el panel | Solo en memoria | No se cachean en Drift ni en SharedPreferences |

## 5. Configuración y secretos

- Lo que se pasa con `--dart-define` queda **dentro del binario**: nunca se ponen secretos (OSM no los requiere; si algún día se usa una API key, debe estar restringida por dominio o paquete).
- `.env` está en `.gitignore`; `.env.example` documenta las variables.

## 6. Checklist para cada PR

- [ ] Sin URLs, tokens ni claves en el código (solo `AppConfig`).
- [ ] Sin `print` ni `debugPrint` de tokens, RUT, teléfonos ni coordenadas del chofer.
- [ ] Los errores de la API se muestran sin detalles internos.
- [ ] Los timers y streams de ubicación se cancelan en `ref.onDispose`.
- [ ] Sin fallbacks a datos de ejemplo (ADR-0006).
