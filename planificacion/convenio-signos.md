# Convenio de signos y ejes de FIM

Fase 0 · 2026-11-27; revisado y **aceptado por el profesor el 2026-11-28**
(ADR-010, figura confirmada).

- **Decisiones del profesor:**
  - continuidad con ERM-I y ERM-II;
  - el cortante va «al revés» respecto a la propuesta inicial;
  - al dibujar ejes, y hacia arriba y z hacia la izquierda (2026-11-28).
- **Consecuencia:** FIM coincide con CALFEM en N, V y M y no hace falta
  conversión.

![Convenio de signos propuesto](figuras/convenio-signos.svg)

## 1. Qué está fijado y qué se propone

| Aspecto | Convenio | Origen | Estado |
|:--|:--|:--|:--|
| Tensiones | Tracción positiva; σ_ij es la componente en la dirección j sobre el plano de normal i; positiva si apunta en el sentido positivo del eje en la cara de normal exterior positiva | `resistencia` (E01, `CLAUDE.md` §3; material del propio profesor) | Coherente con ERM-I; **mantener** |
| Ejes de dibujo | Triedro dextrógiro. **Sección:** y hacia arriba, z hacia la izquierda, x (eje de la pieza) hacia el lector. **Alzado:** x a la derecha, y hacia arriba, z hacia el lector. Gravedad (0, −g, 0) | Profesor (2026-11-28) | Fijado |
| Giros y momentos nodales | Positivos en sentido antihorario en el plano del dibujo: alrededor de +z en el alzado (plano x–y) y alrededor de +x en el plano transversal y–z (ADR-012) | Habitual en cálculo matricial y en CALFEM | Propuesta |
| Ejes locales de barra | x̄ de i a j; ȳ = x̄ girado 90° antihorario | Igual que CALFEM (`beam2e`, `beam2s`) | Propuesta |
| Acciones y desplazamientos nodales | Positivos según x̄, ȳ y giro antihorario en **ambos** extremos | Cálculo matricial | Propuesta |
| Axil N | Positivo a tracción | ERM-I (tracción positiva) | Propuesta, consistente |
| Flector M | Positivo si tracciona la fibra inferior (ȳ < 0): horario en la cara izquierda, antihorario en la derecha | Convenio habitual de Resistencia de Materiales | Fijado (sin objeciones del profesor) |
| Cortante V | Positivo **hacia abajo en la cara izquierda y hacia arriba en la derecha**: según +ȳ en la cara de normal +x̄, como la tensión tangencial τ_xy; dM/dx̄ = −V | Profesor (2026-11-28): «el cortante al revés» | Fijado |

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
| V | −f̄₂ | f̄₅ |
| M | −f̄₃ | f̄₆ |

Equilibrio de la rebanada, con cargas distribuidas (q_x̄, q_ȳ) en ejes
locales: dN/dx̄ = −q_x̄; dV/dx̄ = −q_ȳ; dM/dx̄ = −V.

Tensión normal en flexión compuesta (tracción positiva):
σ_x̄ = N/A − M ȳ / I.

Comprobación: voladizo empotrado en i con carga P hacia abajo en j. Las
acciones en j son f̄₅ = −P y, en i, las reacciones son f̄₂ = P y f̄₃ = PL.
Entonces V = −P en todo el elemento, M_j = 0 y M_i = −PL (flector negativo:
tracciona la fibra superior). Se cumple dM/dx̄ = −V = P, porque M pasa de −PL
en i a 0 en j.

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
| V | dM/dx̄ = −V (cara positiva) | V = −EI v‴ = −dM/dx̄ (criterio de la cara positiva) | **V_FIM = V_CALFEM** |

Con el cortante fijado el 2026-11-28, **FIM y CALFEM coinciden en N, V y M**.
Los resultados de CALFEM (documentación, ADR-001) se comparan sin
conversión; el benchmark B-07 lo comprobará.

## 4. Pendiente

1. ~~Confirmar la figura~~: confirmada el 2026-11-28; ADR-010 aceptada.
2. ~~Plano de la estructura transversal (E04)~~: resuelto el 2026-11-28
   (ADR-012).
   - Plano y–z con x como eje de seguimiento.
   - Sistema computacional 2D X₂D = −z, Y₂D = y, con giro positivo alrededor
     de +x.
   - El signo de M depende del sentido del elemento; los diagramas se
     dibujan del lado traccionado.

## 5. Tres sistemas de referencia (ADR-012)

| Sistema | Ejes | Relación |
|:--|:--|:--|
| Global físico | x (seguimiento), y ↑, z ← en la sección | — |
| Computacional 2D | X₂D → , Y₂D ↑, giro φ antihorario alrededor de +x | X₂D = −z, Y₂D = y; u_X = −u_z, u_Y = u_y, φ = θ_x |
| Local de barra | x̄ de i a j, ȳ = x̄ girado +90° en el plano X₂D–Y₂D | Matriz de transformación de cada barra (cosenos directores en 2D) |

Verificado numéricamente: 16/16 comprobaciones, incluida la coincidencia con
`beam2s` de CALFEM en elementos inclinados y con la conectividad invertida
(ADR-012 §4; benchmarks B-21 a B-24).
