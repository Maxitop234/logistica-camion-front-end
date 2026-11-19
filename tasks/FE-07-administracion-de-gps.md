# FE-07 · Sección Administración de GPS

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-08 |
| Origen | Sección de administración de los teléfonos rastreadores; ADR-0004 del back-end |

## Objetivo
El administrador ve el estado de cada teléfono rastreador: qué chofer y camión tiene, si está transmitiendo, último ping, precisión, batería, permiso de ubicación y versión de la app. Puede desactivar un teléfono.

## Pasos sugeridos
1. Funcionalidad `lib/features/gps/` y sección "GPS" en el menú del administrador.
2. Tabla en escritorio y tarjetas en celular, con estado (transmitiendo, sin señal, inactivo), "último ping hace N s", precisión (m), batería (%), permiso (siempre, en uso o denegado, con una advertencia si no es "siempre"), plataforma y versión.
3. Refresco cada 15 s mientras la vista está abierta.
4. Acción "Desactivar teléfono" con motivo.
5. Texto breve que explique que el GPS es el del teléfono del chofer porque los camiones son arrendados (ADR-0004), útil para la demo.

## Criterios de aceptación
- [ ] El teléfono de prueba aparece al transmitir (FE-03) y pasa a "sin señal" si se apaga su conexión durante una ruta.
- [ ] Un permiso "en uso" o "denegado" queda destacado.
- [ ] Funciona en celular y escritorio.

## Archivos probables
`lib/features/gps/**`, `lib/features/admin/presentation/admin_shell_screen.dart`, `test/features/gps/*`.
