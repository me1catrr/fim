# ADR-008 · `AGENTS.md` canónico y `CLAUDE.md` mínimo

- **Estado:** Aceptada e implementada en la Fase 0 (2026-11-27).

## Contexto

El proyecto se desarrolla con varios asistentes (Claude Code, Codex y otros).
Duplicar instrucciones en varios ficheros produce divergencias.

## Decisión

- `AGENTS.md` es el documento canónico de instrucciones permanentes para
  cualquier asistente.
- `CLAUDE.md` importa `@AGENTS.md` y añade solo lo específico de Claude Code
  (sesiones, *worktrees*, herramientas).
- Las decisiones de arquitectura se registran como ADR; los identificadores de
  módulos (F00–F05), entregables (E00–E05), prototipos (P01–P05), benchmarks
  (B-xx), datos (D-xx), hitos (H-xx) y formalizaciones (L-xx) son permanentes.
- Estados de validación de todo material: borrador IA → revisión científica →
  revisión computacional → revisión tecnológica → **aprobación docente del
  profesor**. Ninguna revisión automática equivale a la aprobación docente.

## Consecuencias

Cualquier cambio de reglas se hace en `AGENTS.md`; `CLAUDE.md` no repite
reglas.
