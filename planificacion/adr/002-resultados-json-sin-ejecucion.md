# ADR-002 · Resultados de referencia en JSON y render sin ejecución

- **Estado:** Aceptada (2026-11-27).

## Contexto

`_quarto.yml` tiene `execute.enabled: false`. Ejecutar Julia durante el render
haría el sitio dependiente de un entorno completo, lento y difícil de
reproducir en CI. `resistencia` resolvió el problema con un JSON de referencia
generado en Julia y un *shortcode* `num` que hace fallar el render si falta un
dato.

## Decisión

- Se mantiene `execute.enabled: false`.
- Los resultados numéricos citados en el texto proceden de
  `data/referencia/*.json`, generados por scripts de `code/julia/referencia/`
  y protegidos por tests de `tests/ciencia/`.
- El texto los incluye mediante el *shortcode* `num` (con unidades y
  decimales explícitos); el render falla si una clave no existe.
- El código mostrado en el libro procede de ficheros probados (*shortcode*
  `codigo`), no de bloques copiados a mano.
- Los módulos JS de los interactivos se prueban con `node:test` contra el mismo
  JSON, con tolerancias absolutas y relativas justificadas (benchmarks B-xx).

## Alternativas consideradas

- `freeze: auto` con ejecución Julia (como `resonancia`): reproducible en
  local, pero obliga a versionar `_freeze/` y no protege frente a cifras
  desincronizadas en el texto.

## Consecuencias

- Una única fuente de verdad numérica para texto, interactivos y tests.
- Regenerar el JSON es un paso explícito documentado, con versión de Julia y de
  `FIM.jl` registradas en el propio fichero.

## Criterios de revisión

Si Quarto o la infraestructura de CI permiten ejecutar Julia de forma barata y
reproducible, reevaluar con un prototipo.
