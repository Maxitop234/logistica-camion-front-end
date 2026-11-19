# ADR-0007: Organización por funcionalidades y capas

- **Estado:** Aceptada
- **Fecha:** 2026-10-28

## Contexto
Dos personas y varios agentes trabajan en paralelo sobre pantallas distintas. Hace falta una estructura predecible para no pisarse.

## Decisión
`lib/features/<funcionalidad>/{domain,data,application,presentation}` y `lib/core/` para lo transversal (API, configuración, base de datos, tema, widgets, zoom). Las dependencias van de `presentation` hacia `application`, `data` y `domain`; `domain` no depende de Flutter.

## Consecuencias
- Cada tarea FE toca principalmente una carpeta de funcionalidad, con menos conflictos de Git.
- Las funcionalidades nuevas (`puntos`, `sensores`, `gps`, `comunicaciones`) siguen el mismo patrón.
