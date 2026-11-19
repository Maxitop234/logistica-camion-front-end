# ADR-0006: Sin datos simulados ni de ejemplo en la app

- **Estado:** Aceptada
- **Fecha:** 2026-11-18
- **Relacionado con:** regla del proyecto: la demo final usa solo datos reales; FE-02, FE-03, FE-04, FE-13

## Contexto
Para avanzar sin back-end se crearon simuladores (flota y GPS) y fallbacks: si la API responde 404, se muestran rutas o KPI de ejemplo, **sin avisar en pantalla**. Así parece funcional algo que no lo es.

## Decisión
- El código de `lib/` no genera, interpola ni inventa datos de dominio. Todo dato visible viene de la API o del GPS del dispositivo.
- Un error de la API (incluido el 404) se muestra como error con reintento (`ErrorRetry`), o como estado vacío si la respuesta es una lista vacía.
- Los datos de prueba viven solo en `test/` (fixtures y `MockClient`).
- Se eliminan `RutasEjemplo`, `kpiDashboardEjemplo`, `ConOrigen.esEjemplo`, `endpointNoImplementado` y la lógica simulada de `FleetMapPollingNotifier` y `LocationBroadcasterNotifier`.

## Alternativas consideradas
- **Mantener los ejemplos con una etiqueta visible "datos de ejemplo":** no resuelve el problema y arriesga mostrarlos en la demo.

## Consecuencias
- Algunas pantallas mostrarán "sin datos" o un error hasta que exista su endpoint. Eso es correcto y obliga a priorizar el back-end.
- Hay que reescribir las pruebas que dependían de los simuladores (FE-13).
