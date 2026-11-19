# ADR-0008: Configuración por entorno con `--dart-define`

- **Estado:** Aceptada
- **Fecha:** 2026-10-28

## Contexto
La misma app apunta a `localhost` (web), a `10.0.2.2` (emulador) o a staging (teléfono real), y no debe tener URLs fijas en el código.

## Decisión
- Toda la configuración se lee con `String.fromEnvironment` en `lib/core/config/app_config.dart`.
- Los valores se pasan con `--dart-define` o `--dart-define-from-file=.env`; `.env.example` documenta cada variable.
- No se guardan secretos: lo definido queda dentro del binario.

## Consecuencias
- Hay un build distinto por entorno.
- FE-12 agrega `APP_ENTORNO` visible en Configuración, para no confundir la demo con el entorno local.
