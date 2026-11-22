# FE-05 · Mantenedor de puntos de reciclaje y sectores

| Campo | Valor |
|---|---|
| Estado | En progreso |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-03, FE-01 |
| Origen | BE-04 (sectores y puntos reales); ADR-0013 del back-end |

## Objetivo
El administrador ve en una lista y en el mapa todos los puntos reales con su sector, días de recolección y estado; puede crear, editar o desactivar puntos, corregir su ubicación en el mapa y ajustar el estado manualmente.

## Pasos sugeridos
1. Nueva funcionalidad `lib/features/puntos/` (domain, data, application, presentation) siguiendo el patrón de `camiones`.
2. Sección "Puntos" en el menú del administrador (`AdminShellScreen`).
3. Vista dividida en escritorio (lista filtrable + mapa) y pestañas en celular. Filtros: sector, estado de llenado, con o sin sensor.
4. Formulario con validación: nombre, dirección, tipo, sector; ubicación marcando en el mapa (tocar o arrastrar) o escribiendo coordenadas.
5. Ajuste manual de estado o porcentaje con confirmación ("Este cambio queda registrado como manual").
6. Gestión de sectores: nombre, días de recolección (selector de días de la semana), frecuencia semanal, y puntos cargados frente a los esperados.
6b. **Bandeja "Por revisar"**: puntos importados con `requiere_revision` (geocodificados o fuera de la zona), para confirmar o mover su ubicación en el mapa. También sirve como **captura manual** de puntos que falten en el CSV: crear puntos tocando el mapa dentro de un sector.
6c. Mostrar si el estado está vigente o es **desconocido** (gris, con el texto "sin medición"), sin pintarlo como vacío.
7. Mostrar el origen del estado (sensor, manual o recolección) y su antigüedad.
8. Desactivar con `MotivoDialog`, como en camiones.

## Criterios de aceptación
- [ ] Se ven todos los puntos importados por BE-04 en el mapa OSM, filtrables por los 12 sectores.
- [ ] La bandeja "Por revisar" queda en cero antes del Hito A.
- [ ] Un punto sin medición se distingue visualmente de uno vacío.
- [ ] Mover un punto en el mapa actualiza sus coordenadas en la API.
- [ ] Un error de validación de la API (p. ej. fuera de la zona) se muestra junto al campo.
- [ ] Funciona en 360 px y en escritorio (harness visual).

## Archivos probables
`lib/features/puntos/**`, `lib/features/admin/presentation/admin_shell_screen.dart`, `test/features/puntos/*`, `test/visual_views_test.dart`.

## Avance (2026-11-21)

Hecho, con BE-03 ya integrado:
- Modelo `Sector`, `SectoresRepository` (`GET /sectores?activo=1`) y `sectoresProvider`.
- `PuntoReciclaje` lee `sector_id`, `requiere_revision`, `estado_vigente` y marca `sinMedicion` cuando la API envía estado y porcentaje en `null`. Sin sector se muestra "Sin sector" (ya no "Centro").
- **Formulario de puntos (paso 4):** el selector usa los 12 sectores reales y envía `sector_id` (se eliminó la lista cerrada de 5 sectores inventados). Al crear sin elegir sector, la API asigna el del punto más cercano y lo deja por revisar. El nivel es opcional: vacío = sin medición, y al editar solo se envía si cambió, para no registrar un ajuste manual en cada edición.
- Pruebas: `test/features/puntos/sectores_y_puntos_domain_test.dart` y `formulario_sectores_test.dart`.

Pendiente: mostrar "sin medición" en el mapa, la lista y el detalle (paso 6c; hoy el mapa y el detalle aún lo pintan como 0 %), filtros por sector (paso 3), gestión de sectores (paso 6), bandeja "Por revisar" (paso 6b) y mostrar los errores de la API junto al campo.
