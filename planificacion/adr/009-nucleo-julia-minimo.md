# ADR-009 · Núcleo Julia mínimo para verificar prototipos

- **Estado:** Aceptada (2026-11-27). **Implementación autorizada el
  2026-11-28** en la oleada 1 (Fase 3 adelantada parcialmente: núcleo
  mínimo, un único responsable y benchmarks progresivos; véase
  [oleada-1.md](../oleada-1.md)).

## Contexto

El prototipo P02 (ensamblaje matricial) debe contrastarse con el motor de
referencia en Julia, pero `FIM.jl` se desarrolla en la Fase 3. Sin un núcleo de
referencia previo habría una dependencia circular.

## Decisión

- En la Fase 2 se implementa un **núcleo Julia mínimo**, limitado a lo que
  necesitan P01–P03: tensores y autovalores (P01), matrices elementales de barra
  y viga 2D, transformación, ensamblaje y resolución para ≥3 benchmarks (P02),
  geometría paramétrica del colector (P03).
- Cada función con tests independientes (soluciones analíticas y benchmarks).
- En la Fase 3 ese núcleo evoluciona hacia `FIM.jl`, con los mismos tests; no se
  reescribe desde cero.
- Los nombres siguen el mapeo propuesto en el
  [estudio de CALFEM](../estudio-calfem-y-referencias.md).

## Consecuencias

Los prototipos se validan pronto contra Julia y el núcleo se diseña desde el
principio con la especificación común del colector.
