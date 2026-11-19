# Seguridad del cliente Flutter

Los controles del servidor, las brechas conocidas de la API y el marco legal (Ley 19.628, Ley 21.719, art. 5° del Código del Trabajo) están en [`../../logistica-camion-back-end/docs/SECURITY.md`](../../logistica-camion-back-end/docs/SECURITY.md). Aquí va lo que depende de la app.

## 1. Sesión y token

| Tema | Estado actual | Riesgo | Acción |
|---|---|---|---|
| Almacenamiento del token | `SharedPreferences` (`auth_token`) en texto plano; en web, `localStorage` | En móvil, el token es legible con acceso al dispositivo o a un respaldo; en web, expuesto ante XSS | FE-12: `flutter_secure_storage` en Android/iOS (Keystore/Keychain); en web mantener el token, sin HTML de terceros y con CSP |
| Expiración | Los tokens no expiran hoy (S-03 del back-end) | Un token robado sirve indefinidamente | BE-02 agrega la expiración; la app ya cierra sesión ante un 401 |
| Logout | Borra la sesión local y revoca el token en la API (si hay red) | — | — |
| Cuenta desactivada | La API responde 403 y revoca los tokens | — | Mostrar el mensaje y volver al login |

## 2. Comunicación

- **HTTPS obligatorio** fuera del entorno local. Android bloquea HTTP en claro por defecto (bien); no agregar `usesCleartextTraffic` en el manifiesto de release.
- **Falta el permiso `INTERNET` en `android/app/src/main/AndroidManifest.xml`.** Flutter solo lo declara en los manifiestos de debug y profile, así que un APK release no se conecta. Lo agrega FE-12.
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
