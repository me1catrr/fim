# ADR-010 · Convenio de signos y ejes

- **Estado:** **Aceptada** (2026-11-28). El profesor confirmó la figura de
  [convenio-signos.md](../convenio-signos.md).

## Contexto

El alumnado llega de ERM-I y continuará en CAE (655013). CALFEM, referente
metodológico de `FIM.jl` y documentación del curso (ADR-001), usa para el
cortante el criterio de la cara positiva (V = −EI v‴). Las acciones nodales
del cálculo matricial y los esfuerzos internos de una sección son
representaciones distintas y suelen confundirse.

## Decisiones del profesor

- **2026-11-27:**
  - un único convenio docente, coherente con ERM-I y ERM-II, en todo el
    libro, el código y los interactivos;
  - aprobarlo solo tras revisar una figura inequívoca.
- **2026-11-28:**
  - **el cortante, al revés** que en la propuesta inicial. V es positivo
    hacia abajo en la cara izquierda y hacia arriba en la derecha, es decir,
    según +ȳ en la cara de normal +x̄;
  - **ejes de dibujo:** y hacia arriba y z hacia la izquierda.

## Convenio

[convenio-signos.md](../convenio-signos.md) y su figura:

- **Ejes:** triedro dextrógiro.
  - En la sección: y ↑, z ←, x (eje de la pieza) hacia el lector.
  - En alzado: x →, y ↑, z hacia el lector.
- **Ejes locales:** x̄ de i a j; ȳ = x̄ girado +90°.
- **Acciones nodales:** positivas según los ejes locales.
- **Esfuerzos internos:**
  - N positivo a tracción;
  - M positivo si tracciona la fibra inferior;
  - V positivo según +ȳ en la cara positiva.
- **Ecuaciones:** dM/dx̄ = −V; dV/dx̄ = −q_ȳ; dN/dx̄ = −q_x̄.
- **Correspondencia con CALFEM:** coinciden N, V y M; no hay conversión.

## Consecuencias

- `FIM.jl` devolverá esfuerzos con este convenio. Los contrastes con
  resultados de CALFEM se hacen sin cambiar signos.
- Cualquier cambio posterior obliga a revisar a la vez el libro, el código,
  los interactivos y los datos de referencia.
- **Cuestión abierta, antes de la Fase 2:** plano de modelización de la
  estructura transversal del colector (E04).
  - Con x como eje de seguimiento, la sección transversal es el plano y–z.
  - La especificación usa hoy x–y con z según el eje.
