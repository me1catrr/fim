# ADR-006 · Infraestructura editorial en una extensión local

- **Estado:** Aceptada (2026-11-27). Implementación en la Fase 1.

## Contexto

`resistencia` y `resonancia` tienen filtros Lua, *shortcodes*, estilos y
motores de ejercicios maduros, dispersos en `scripts/` y `recursos/`. El
profesor quiere poder extraer en el futuro una extensión común para sus
proyectos, pero sin crearla todavía ni modificar los repositorios de origen.

## Decisión

- Lo que FIM copie o adapte se agrupa en `_extensions/fim/`: filtros Lua
  (cajas editoriales, `pregunta`, `num`, `codigo`), SCSS y recursos JS
  asociados.
- Cada componente lleva registro en [procedencia](../procedencia.md)
  (repositorio, commit, archivo, licencia, modificaciones) y conserva sus
  tests.
- FIM no depende de rutas locales, submódulos ni de la presencia de otros
  repositorios.

## Consecuencias

Extraer en el futuro una extensión compartida consistirá en mover
`_extensions/fim/` a su propio repositorio, sin rediseñar la integración.
