# ADR-0009: Token de sesión en almacenamiento seguro

- **Estado:** Aceptada
- **Fecha:** 2026-12-07

## Contexto
El token de Sanctum (30 días para el chofer, 12 horas para el administrador) se guardaba en `SharedPreferences`, un archivo XML legible con acceso a los datos de la app o a un respaldo.

## Decisión
- El token vive en `flutter_secure_storage` 11.2.0 (clave `auth_token`): Keystore en Android (RSA-OAEP + AES-GCM), Keychain en iOS. Se cargó la versión estable más reciente, mantenida (publicada 2026-09), con minSdk 24, igual al de Flutter.
- `AlmacenSesion` (`features/auth/data/almacen_sesion.dart`) lo carga en `main()` antes de `runApp`, lo mantiene en memoria para lecturas síncronas y se inyecta con `almacenSesionProvider`; las pruebas usan `AlmacenSeguroMemoria`.
- Migración sin cerrar sesiones: si hay token en `SharedPreferences`, se copia, se verifica la lectura y recién entonces se borra. Si el almacén falla, se conserva el antiguo y se reintenta al siguiente inicio. Si el almacén falla al guardar, la sesión queda solo en memoria; nunca se escribe en texto plano.
- Quedan en `SharedPreferences`: rol, correo, nombre, avatar, id de usuario y banderas (activo, cambio de clave, cuenta protegida, dos pasos). Son datos para dibujar la pantalla, no credenciales; el servidor decide los permisos con el token. Tema, zoom y filtros tampoco son sensibles.
- Android: `allowBackup=false` y reglas que excluyen todo del respaldo y de la transferencia entre equipos.
- Web: el paquete cifra con WebCrypto, pero la llave queda junto al dato en `localStorage`: es ofuscación. Se acepta; lo mitiga el token de 12 horas del administrador.

## Consecuencias
- Un teléfono robado y extraído ya no revela el token; con root o la app abierta sigue siendo usable.
- Al restaurar la app en otro teléfono hay que iniciar sesión de nuevo.
- En Linux de escritorio el paquete requiere `libsecret` (solo relevante para la demo en Linux).
