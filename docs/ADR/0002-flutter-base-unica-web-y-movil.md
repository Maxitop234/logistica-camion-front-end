# ADR-0002: Flutter como base única para el panel web y la app del chofer

- **Estado:** Aceptada
- **Fecha:** 2026-10-24
- **Relacionado con:** ADR-0004 del back-end (GPS desde el teléfono); panel responsivo para web y móvil

## Contexto
Se desconoce el sistema operativo de los teléfonos de los choferes. El administrador necesita un panel usable en el computador y en el celular, y el equipo es de dos personas con cuatro sprints.

## Decisión
Una sola aplicación Flutter (Android, iOS y web) con dos experiencias según el rol: el panel `administrador` (pensado para web, responsivo) y la app `chofer` (pensada para móvil, con GPS en segundo plano y modo offline).

## Alternativas consideradas
- **PWA:** los navegadores limitan el GPS en segundo plano y la sincronización offline, que son críticos para el chofer.
- **Panel en Laravel (Blade/Inertia) + app móvil aparte:** dos bases de código de UI para dos personas.
- **Nativo (Kotlin + Swift):** doble esfuerzo.

## Consecuencias
- Los modelos y el cliente HTTP se comparten entre el panel y la app.
- El panel web hereda las limitaciones de Flutter web (tamaño inicial, SEO irrelevante aquí).
- Cada pantalla debe probarse en celular y escritorio (harness visual).
