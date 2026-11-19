# FE-06 · Mantenedor de kits de sensores

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-05, BE-06 |
| Origen | Sección de administración de los kits de sensores; ADR-0012 del back-end |

## Objetivo
Sección "Sensores" donde se registra cada kit, se asocia a un punto, se obtiene su token, y se ven su estado, batería, señal y lecturas reales.

## Pasos sugeridos
1. Funcionalidad `lib/features/sensores/` y sección en el menú del administrador.
2. Lista con un indicador de estado (activo, sin reporte, batería baja, falla, inactivo; con texto, no solo color), punto asociado, último reporte ("hace N min"), batería (V y %) y RSSI (dBm con una etiqueta: buena, regular o débil).
3. Formulario: código de hardware (MAC), punto (buscador), tipo de sensor, conectividad, altura del contenedor, zona ciega, intervalo de lectura y foto de la instalación.
4. Al crear o rotar el token: un diálogo que lo muestra **una sola vez**, con botón de copiar y la advertencia de que no se volverá a mostrar.
5. Detalle con un gráfico de las lecturas (porcentaje en el tiempo) usando `eco_charts.dart`, más la tabla de las últimas lecturas.
6. La foto de instalación se muestra en el detalle (evidencia de "cómo se mide").

## Criterios de aceptación
- [ ] El sensor real del piloto (IOT-02) aparece con su última lectura y su batería reales.
- [ ] El token se ve una sola vez; al volver a abrir el detalle no aparece.
- [ ] El gráfico refleja las lecturas reales del periodo elegido.
- [ ] Funciona en celular y escritorio.

## Archivos probables
`lib/features/sensores/**`, `lib/features/admin/presentation/admin_shell_screen.dart`, `test/features/sensores/*`.
