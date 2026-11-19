# ADR-0001: Registrar las decisiones de arquitectura con ADR

- **Estado:** Aceptada
- **Fecha:** 2026-11-18

## Contexto
El cliente se desarrolla con agentes de IA y en paralelo con el back-end. Varias decisiones (Flutter único, Riverpod, Drift, mapas) solo estaban en documentos externos o en el código.

## Decisión
Las decisiones del cliente se registran en `docs/ADR/` con la plantilla del back-end. Las que afectan a ambos repos viven en el repo con la mayor parte de la implementación y se enlazan desde el otro.

## Consecuencias
Los agentes saben qué está decidido; cualquier cambio de rumbo deja un registro.
