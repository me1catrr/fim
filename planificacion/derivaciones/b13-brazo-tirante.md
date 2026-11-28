# B-13 · Brazo en voladizo reforzado con un tirante

Fase 0 · 2026-11-27 · Estado: `borrador-ia` + **verificación numérica
preliminar** (método directo de rigidez frente a la solución por
flexibilidad, §6). Pendiente de revisión científica del profesor y de
contraste con CALFEM (Fase 2).

![Esquema de B-13](../figuras/b13-brazo-tirante.svg)

Conecta F02 (brazo aislado, E02), F03 (hiperestaticidad, E03) y F04
(rigidez, E04). Es también candidato a una formalización en Lean (L-03,
L-07 y L-08).

## 1. Planteamiento

- **Ejes:** sistema computacional 2D de ADR-012 (X₂D = −z, Y₂D = y). Los
  «x, y» de esta derivación y de su figura son X₂D e Y₂D (nota del
  2026-11-28, revisión de N1, H8).
- **Geometría:** brazo AB horizontal de longitud L, empotrado en A = (0, 0),
  extremo B = (L, 0). Tirante articulado entre C = (0, h) y B.
  L_t = √(L² + h²); sen α = h / L_t; cos α = L / L_t (α: ángulo entre el
  brazo y el tirante en B).
- **Materiales y secciones:** brazo E, A, I; tirante E_t, A_t.
- **Carga:** fuerza P vertical hacia abajo en B.
- **Hipótesis:** pequeños desplazamientos; elástico lineal; Euler–Bernoulli
  (sin deformación por cortante); el tirante solo trabaja a axil; **se
  incluye la deformación axil del brazo** (el elemento de pórtico la
  contiene); sin pandeo del brazo comprimido (itinerario C).
- **Grado de hiperestatismo:** 1. Incógnita hiperestática: el esfuerzo del
  tirante X (tracción positiva).

> Corrección respecto a la primera versión del catálogo: la fórmula
> δ = P/(k_b + k_t) suponía el brazo axialmente rígido. Se mantiene como caso
> límite (§4), pero la referencia general incluye el término axil del brazo.

## 2. Solución por flexibilidad

**Estructura base:** voladizo AB sin tirante, sometido a P y a la pareja de
fuerzas X del tirante.

Sea e = (cos α, −sen α) el vector unitario de C a B. El tirante, con
esfuerzo X, actúa sobre B con la fuerza −X e = X(−cos α, sen α): una
componente vertical X sen α hacia arriba y una horizontal X cos α que
comprime el brazo.

Desplazamientos de B en la estructura base (voladizo):

- vertical hacia abajo: δ_v = (P − X sen α) L³ / (3EI);
- horizontal: u_B = −X cos α · L / (EA) (acortamiento del brazo).

**Compatibilidad:** el alargamiento del tirante, X L_t / (E_t A_t), debe
coincidir con el desplazamiento de B proyectado sobre e:

Δ = u_B cos α − v_B sen α = −X cos²α L/(EA) + (P − X sen α) sen α L³/(3EI)

Igualando, Δ = X L_t / (E_t A_t):

**X = P sen α (L³/3EI) / f₁₁**,  con
**f₁₁ = sen²α L³/(3EI) + cos²α L/(EA) + L_t/(E_t A_t)**.

En la forma canónica f₁₁ X + δ₁P = 0, el término de carga vale
δ₁P = −P sen α L³/(3EI).

**Resultados derivados:**

- flecha de B: δ = (P − X sen α) L³ / (3EI);
- desplazamiento horizontal de B: u_B = −X cos α L / (EA);
- axil del brazo: N_AB = −X cos α (compresión);
- reacciones en A: H_A = X cos α, V_A = P − X sen α y **momento de
  reacción +(P − X sen α) L**, antihorario y positivo según ADR-010. El
  **flector** en el empotramiento es M(0) = −(P − X sen α) L: negativo,
  tracciona la fibra superior. Corregido el 2026-11-28 a partir de la
  revisión de N1 (H7), porque antes se confundían reacción y flector;
- reacción en C: X(−cos α, sen α).

## 3. Comprobaciones energéticas

- **Menabrea / Castigliano:** con U(X) = (P − X sen α)² L³/(6EI) +
  (X cos α)² L/(2EA) + X² L_t/(2 E_t A_t), la condición ∂U/∂X = 0 reproduce
  la ecuación de compatibilidad del §2.
- **Clapeyron:** ½ P δ = U(X) en la solución.

## 4. Casos límite

| Límite | Resultado | Relación |
|:--|:--|:--|
| E_t A_t → 0 (sin tirante) | X → 0; δ → P L³/(3EI) | Reproduce B-08 / E02 |
| EA → ∞ (brazo axialmente rígido) | δ = P / (k_b + k_t), k_b = 3EI/L³, k_t = E_t A_t sen²α / L_t | Fórmula de la primera versión |
| EA → ∞ y E_t A_t → ∞ | δ → 0; X sen α → P | Apoyo rígido en B |
| h → 0 (α → 0) | El tirante queda alineado con el brazo y deja de aportar rigidez vertical: X sen α → 0 y δ → P L³/(3EI) | El sistema sigue siendo regular gracias a la flexión del brazo; útil para discutir la eficacia de un refuerzo según su ángulo |

## 5. Resolución por el método directo de rigidez

- Modelo: un elemento de pórtico A–B (6 GDL) y un elemento de barra
  articulada C–B (4 GDL). GDL libres: (u_B, v_B, φ_B); A y C fijos.
- K_libre = K_pórtico[B, B] + K_barra[B, B] (solo en u_B y v_B);
  F = (0, −P, 0). Se resuelve K_libre d = F sin inversa explícita.
- Esfuerzo del tirante: N = (E_t A_t / L_t) (d_B − d_C) · e.

## 6. Verificación numérica preliminar

Script independiente en Julia 1.12.3 (solo biblioteca estándar), ejecutado
el 2026-11-27 **fuera del repositorio**; no forma parte de FIM. Datos
sintéticos: L = 2 m, h = 1 m, E = E_t = 210 GPa, A = 2·10⁻³ m²,
I = 4·10⁻⁶ m⁴, A_t = 3·10⁻⁴ m², P = 5 kN.

| Magnitud | Flexibilidad (§2) | Rigidez (§5) | Error relativo |
|:--|:--|:--|:--|
| X = N_tirante | 1,0528601558·10⁴ N | 1,0528601558·10⁴ N | 1,7·10⁻¹⁶ |
| δ (flecha de B) | 9,2528965559·10⁻⁴ m | 9,2528965559·10⁻⁴ m | 3,6·10⁻¹⁵ |
| u_B | −4,4843178652·10⁻⁵ m | −4,4843178652·10⁻⁵ m | 3,0·10⁻¹⁶ |
| ½ P δ frente a U | 2,3132241390 J | — | 3,3·10⁻¹⁵ |

- Equilibrio global con las reacciones de rigidez: ΣF_x = 0;
  |ΣF_y| ≈ 9·10⁻¹³ N; |ΣM_A| ≈ 2·10⁻¹² N·m (P·L = 10⁴ N·m).
- Límite sin tirante: δ = 1,587302·10⁻² m = P L³/(3EI).
- Límite rígido: δ ≈ 10⁻¹⁵ m.
- Lectura física: con estos datos el tirante (X sen α ≈ 4,7 kN) recoge cerca
  del 94 % de la carga, y la flecha se reduce unas 17 veces respecto al
  voladizo.

## 7. Pendiente

1. Contraste con resultados de CALFEM 3.6 (`beam2e` + `bar2e`), usados como
   documentación de referencia (ADR-001) y obtenidos por el equipo docente.
   Desde el 2026-11-28 FIM y CALFEM comparten el convenio de N, V y M
   ([convenio de signos](../convenio-signos.md)), así que no hay conversión.
2. Revisión científica del profesor (hipótesis, signos de reacciones,
   interpretación).
3. Valores numéricos definitivos ligados a la especificación del colector
   (E03), en lugar de los datos sintéticos de prueba.
