# ADR-010 · Convenio de signos

- **Estado:** Propuesta. Pendiente de contrastar con el material de ERM-I y
  ERM-II y de aprobación docente.

## Contexto

El alumnado llega de ERM-I y continuará en CAE (655013). CALFEM, referente
metodológico de `FIM.jl`, usa para el cortante el criterio de la cara
positiva (V = −EI v‴), distinto del habitual en Resistencia de Materiales.
Las acciones nodales del cálculo matricial y los esfuerzos internos de una
sección son representaciones distintas y suelen confundirse.

## Decisión del profesor (2026-11-27)

- Un único convenio docente, **coherente con ERM-I y ERM-II**, en todo el
  libro, el código y los interactivos.
- No adoptar automáticamente el de CALFEM; documentar la conversión en cada
  comparación.
- Aprobar el convenio exacto solo tras revisar una figura inequívoca.

## Propuesta

[convenio-signos.md](../convenio-signos.md) y su figura: ejes globales y
locales, acciones nodales positivas según ejes locales, N positivo a
tracción, M positivo si tracciona la fibra inferior, V con dM/dx̄ = V; y
correspondencia con CALFEM: N y M iguales, V_FIM = −V_CALFEM.

## Consecuencias

- `FIM.jl` devolverá esfuerzos con este convenio; los tests de contraste con
  CALFEM aplicarán la conversión del cortante de forma explícita.
- Cualquier cambio posterior obliga a revisar a la vez el libro, el código,
  los interactivos y los datos de referencia.
