# ADR-0003: Riverpod (Notifier/AsyncNotifier) para el estado

- **Estado:** Aceptada
- **Fecha:** 2026-10-28

## Contexto
La app tiene estado asíncrono (API), estado con timers (polling y GPS) y dependencias que deben poder sustituirse en las pruebas (cliente HTTP, base de datos, preferencias).

## Decisión
- `flutter_riverpod` 3 con `Notifier` y `AsyncNotifier`; providers de infraestructura sobrescribibles en las pruebas.
- Los timers y streams viven en notifiers `autoDispose` y se cancelan en `ref.onDispose`.
- No se usan `StateNotifier` ni `ChangeNotifier`.

## Alternativas consideradas
- **Bloc:** más ceremonia para un equipo pequeño.
- **Provider o setState:** no escala bien a polling, offline e inyección en pruebas.

## Consecuencias
Las pruebas sustituyen `httpClientProvider` por un `MockClient` y la base de datos por una en memoria, sin código especial en producción.
