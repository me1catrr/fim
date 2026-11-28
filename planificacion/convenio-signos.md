# Convenio de signos de FIM (propuesta)

Fase 0 · 2026-11-27 · Estado: **propuesta pendiente de aprobación docente**
(ADR-010). Decisión del profesor: mantener el convenio de ERM-I y ERM-II por
continuidad docente y documentar la correspondencia con CALFEM. El convenio
exacto de esfuerzos debe contrastarse con el material que usa el alumnado.
La guía de ERM-I (en `privado/`) incluye los criterios de signos de los
esfuerzos en su tema 3, pero no los detalla. Hacen falta los apuntes o la
bibliografía básica.

![Convenio de signos propuesto](figuras/convenio-signos.svg)

## 1. Qué está fijado y qué se propone

| Aspecto | Convenio | Origen | Estado |
|:--|:--|:--|:--|
| Tensiones | Tracción positiva; σ_ij es la componente en la dirección j sobre el plano de normal i; positiva si apunta en el sentido positivo del eje en la cara de normal exterior positiva | `resistencia` (E01, `CLAUDE.md` §3; material del propio profesor) | Coherente con ERM-I; **mantener** |
| Ejes globales | x horizontal, y vertical hacia arriba, z hacia el lector (dextrógiro); gravedad (0, −g, 0) | Especificación del colector | Propuesta |
| Giros y momentos nodales | Positivos en sentido antihorario (alrededor de +z) | Habitual en cálculo matricial y en CALFEM | Propuesta |
| Ejes locales de barra | x̄ de i a j; ȳ = x̄ girado 90° antihorario | Igual que CALFEM (`beam2e`, `beam2s`) | Propuesta |
| Acciones y desplazamientos nodales | Positivos según x̄, ȳ y giro antihorario en **ambos** extremos | Cálculo matricial | Propuesta |
| Axil N | Positivo a tracción | ERM-I (tracción positiva) | Propuesta, consistente |
| Flector M | Positivo si tracciona la fibra inferior (ȳ < 0): horario en la cara izquierda, antihorario en la derecha | Convenio habitual de Resistencia de Materiales | **Por confirmar con ERM-I/ERM-II** |
| Cortante V | Positivo hacia arriba en la cara izquierda y hacia abajo en la derecha, de modo que dM/dx̄ = V | Convenio habitual de Resistencia de Materiales | **Por confirmar con ERM-I/ERM-II** |

## 2. Esfuerzos internos frente a fuerzas nodales

No son la misma representación:

- Las **acciones nodales** f̄ = (f̄₁ … f̄₆) son fuerzas y momentos que actúan
  sobre el elemento en sus extremos, positivos según los ejes locales en
  ambos extremos (panel c de la figura).
- Los **esfuerzos internos** N, V, M son resultantes de tensiones sobre una
  sección, con signo definido por su efecto (tracción, flexión positiva), no
  por el sentido de un eje (panel d).

Relaciones (extremo i = cara izquierda del elemento, j = cara derecha):

| Esfuerzo | Extremo i | Extremo j |
|:--|:--|:--|
| N | −f̄₁ | f̄₄ |
| V | f̄₂ | −f̄₅ |
| M | −f̄₃ | f̄₆ |

Equilibrio de la rebanada, con cargas distribuidas (q_x̄, q_ȳ) en ejes
locales: dN/dx̄ = −q_x̄; dV/dx̄ = q_ȳ; dM/dx̄ = V.

Tensión normal en flexión compuesta (tracción positiva):
σ_x̄ = N/A − M ȳ / I.

Comprobación: voladizo empotrado en i con carga P hacia abajo en j. Las
acciones en j son f̄₅ = −P y, en i, las reacciones son f̄₂ = P y f̄₃ = PL.
Entonces V = P en todo el elemento, M_j = 0 y M_i = −PL (flector negativo:
tracciona la fibra superior), como corresponde.

## 3. Correspondencia con CALFEM

Comprobado en el código fuente de `beam2s.m` (CALFEM MATLAB,
<https://github.com/CALFEM/calfem-matlab/blob/master/fem/beam2s.m>,
consultado el 2026-11-27): N = EA u′, M = EI v″, V = −EI v‴, en ejes
locales con ȳ = x̄ girado 90° antihorario.

| Magnitud | FIM (propuesta) | CALFEM | Conversión |
|:--|:--|:--|:--|
| Ejes locales | x̄ de i a j, ȳ a +90° | Igual | — |
| GDL nodales | (u, v, φ), giro antihorario | Igual (`beam2e`) | — |
| N | Tracción positiva | N = EA u′ (tracción positiva) | N_FIM = N_CALFEM |
| M | Positivo si tracciona ȳ < 0 | M = EI v″ (mismo criterio) | M_FIM = M_CALFEM |
| V | dM/dx̄ = V | V = −EI v‴ = −dM/dx̄ (criterio de la cara positiva) | **V_FIM = −V_CALFEM** |

La conversión del cortante se documentará en cada ejemplo del libro que
compare con CALFEM y se probará en el benchmark B-07.

## 4. Pendiente

1. Contrastar los convenios de M y V con los apuntes de ERM-I y ERM-II o con
   su bibliografía básica (ERM-I: Beer y Johnston, Vázquez; ERM-II:
   Rodríguez-Avial). Las guías no fijan el convenio.
2. Si ERM-I usa y hacia abajo u otro criterio de cortante, rehacer la figura
   y la tabla de relaciones antes de aprobar el ADR-010.
3. Aprobación docente del profesor.
