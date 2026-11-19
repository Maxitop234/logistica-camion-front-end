# FE-09 · Licencias en la sección Choferes

| Campo | Valor |
|---|---|
| Estado | Pendiente |
| Prioridad | P0 |
| Responsable sugerido | Nelson |
| Depende de | BE-12 |
| Origen | La clase de licencia declarada no tiene respaldo verificable; ADR-0010 del back-end |

## Objetivo
Desde Choferes se carga la licencia con su respaldo documental, se verifica o rechaza, y se ve claramente quién está habilitado para conducir qué camión.

## Pasos sugeridos
1. Modelo `Licencia` y repositorio (`GET/POST /choferes/{id}/licencia`, `POST …/verificar`), con subida multipart (`http.MultipartRequest`) de PDF o imagen; en web, con selector de archivos.
2. En la lista de choferes: una insignia de licencia (pendiente, verificada, rechazada, vencida o por vencer) con texto.
3. Detalle del chofer: clase, municipalidad, fecha del próximo control, documentos (abiertos con la URL firmada), historial de verificaciones.
4. Acción "Verificar" o "Rechazar" con observación obligatoria al rechazar.
5. En Camiones: campo **peso bruto vehicular** en el formulario; al asignar un chofer, mostrar el error 422 de la API si su licencia no lo habilita, y filtrar o advertir de antemano a los choferes no habilitados.
6. Quitar la selección libre de clase sin respaldo del formulario de alta (la clase la define la licencia cargada).

## Criterios de aceptación
- [ ] No se puede asignar un camión de más de 3.500 kg de PBV a un chofer con licencia B o sin verificar; el motivo se ve en pantalla.
- [ ] Los documentos se abren solo desde el panel y caducan (URL firmada).
- [ ] La insignia "por vencer" aparece 30 días antes del control.
- [ ] Funciona en celular y escritorio.

## Archivos probables
`lib/features/choferes/{domain,data,application,presentation}/*`, `lib/features/camiones/presentation/camion_form_dialog.dart`, `lib/core/api/api_client.dart` (multipart), `test/features/choferes/*`.
