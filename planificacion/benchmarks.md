# Catálogo de benchmarks (B-xx)

Especificación de los casos de verificación que deberán superar el núcleo
Julia mínimo (Fase 2), `FIM.jl` (Fase 3) y los módulos JavaScript de los
interactivos.

**Estado de implementación** (actualizado el 2026-11-30; el detalle de cada
caso está en `code/julia/FIM.jl/` y en `data/referencia/`):

| Estado | Benchmarks |
|:--|:--|
| Implementado en `main`, con solución analítica independiente | B-01 y B-02 (N1b), B-03, B-04, B-06 y B-08 (N2a), B-05 y B-09 a B-12 (N2b), B-13 (N1), B-14 y B-21 a B-23 (N2c). B-18 queda cubierto en la práctica por B-09–B-12 con n = 1, 2 y 4 |
| Implementado en `main`, con contraste externo (datos de CALFEM 3.6.16 en `data/externos/calfem/`) | B-07 y B-24 (N2d, #34) |
| Implementado en `main` (N3, #36) | B-25 (g = 9,81 m/s², HIP) |
| Implementado en `main` (N4, #46) | B-17, B-26 y B-27. B-27 es sintético y su uso en E05 sigue pendiente de D2. En B-27 la pendiente se ajusta con n_el = 8 a 16: con n_el = 32 el error relativo (≈ 8·10⁻⁸) cae bajo el suelo de redondeo del contrato (10³·rtol_resolucion(κ), κ ≈ 1,7·10⁶) |
| Especificado, sin implementar | B-15, B-16, B-19 y B-20 |

**Alcance de B-07 y B-24 (N2d):** se contrastan desplazamientos, reacciones
y esfuerzos N, V y M en los extremos y puntos de `beam2s`. **No** se
contrastan las interpolaciones `edi`/`eci` de desplazamientos dentro del
elemento, porque FIM.jl no tiene esa función. La comparación es componente
a componente, con una escala por componente U_j = Ub_j + √n‖u‖∞: Ub estima el
error de FIM y √n‖u‖∞ el de la resolución de CALFEM (LU sin escalar), con
margen. Es una cota numérica en SI, no dimensionalmente homogénea. La única
excepción al criterio general es la **clasificación** VE/CI, que se hace por
bloques.

## Criterios generales

- **Hipótesis por defecto:** pequeñas deformaciones, material elástico
  lineal, isótropo y homogéneo; modelo plano salvo indicación; Euler–Bernoulli
  en vigas; cargas estáticas.
- **Unidades:** SI (N, m, Pa). Las magnitudes se especifican de forma
  simbólica; los juegos de valores numéricos se fijan al implementar, con
  órdenes de magnitud realistas (acero: E ≈ 2,1·10¹¹ Pa).
- **Comparación:** |a − b| ≤ atol + rtol·|b|, componente a componente.
  - `rtol`: 1e-10 en soluciones analíticas resueltas con aritmética
    `Float64` en sistemas pequeños; 1e-9 en el contraste JS ↔ Julia. Se
    justifica con el número de condición de **K** (rtol ≳ κ(K)·eps).
  - `atol`: 1e-12 × magnitud característica del problema (por ejemplo
    PL/EA para desplazamientos axiales, PL³/EI para flechas, P para fuerzas),
    para evitar falsos fallos en componentes nulas.
  - **Tolerancia de verificación científica** (todo lo anterior): compara
    una solución con su referencia independiente. Se justifica caso a caso
    con el condicionamiento y la escala, sin un valor universal
    (oleada 1, revisión de N0).
  - **Tolerancia de reproducibilidad** (otra cosa): compara un JSON
    regenerado con el versionado, para admitir redondeos entre plataformas.
    Se justifica en `comprobar_referencias.jl` y no sustituye a la anterior.
  - Convergencia: pendiente observada en escala log–log con tolerancia ±0,1.
  - Datos experimentales: tolerancia según la incertidumbre declarada en su
    ficha (D-xx).
- **Tipos de referencia:** `analítica` (solución cerrada), `propia`
  (implementación FIM), `independiente` (resultados de CALFEM u otra biblioteca, usados como documentación: ADR-001),
  `experimental` (datos medidos con ficha).
- **Cada benchmark comprueba además:** equilibrio global (reacciones +
  cargas = 0), simetría de **K**, ausencia de modos rígidos tras imponer el
  contorno (rango completo) y, cuando proceda, igualdad entre trabajo de las
  cargas y energía de deformación (teorema de Clapeyron).

## Catálogo

| ID | Cap. | Caso | Magnitudes de control | Referencia | Tipo |
|:--|:--|:--|:--|:--|:--|
| B-01 | F01 | Tensor de tensiones con estructura conocida [[a, b, 0], [b, a, 0], [0, 0, c]] | Principales a+b, a−b, c; invariantes I₁, I₂, I₃ | Analítica | analítica |
| B-02 | F01 | Energía de deformación isótropa con deformaciones aleatorias (semilla fija) | W > 0 si μ > 0 y 3λ + 2μ > 0; W = ½ σ:ε | Analítica | analítica |
| B-03 | F04 | Dos muelles en serie, extremo fijo, fuerza F en el extremo libre | Nudos 1 (fijo), 2 y 3 (libre): u₂ = F/k₁, u₃ = F(1/k₁ + 1/k₂); N₁ = N₂ = F; reacción −F | Analítica | analítica |
| B-04 | F02/F04 | Barra empotrada–libre, carga axial P en el extremo | δ = PL/(EA); N = P | Analítica | analítica |
| B-05 | F04/F05 | Barra empotrada–libre con carga axial uniforme q | u(L) = qL²/(2EA); con elementos lineales y cargas consistentes, desplazamientos nodales exactos | Analítica | analítica |
| B-06 | F04 | Celosía simétrica de dos barras (ángulo θ con la horizontal), carga vertical P en el nudo común | N = −P/(2 sen θ) (compresión, ADR-010); δ = PL/(2EA sen²θ) | Analítica | analítica |
| B-07 | F04 | Celosía plana del ejemplo `exs_bar2` de CALFEM y pórtico plano de `exs_beam2` (datos adaptados con atribución MIT; ver estudio de CALFEM) | Desplazamientos, esfuerzos y reacciones | CALFEM Python 3.6.16 | independiente |
| B-08 | F02/F04 | Voladizo con carga puntual P en el extremo | δ = PL³/(3EI); θ = PL²/(2EI); M_emp = −PL (tracciona la fibra superior, ADR-010) | Analítica | analítica |
| B-09 | F02/F04 | Voladizo con carga uniforme q | δ = qL⁴/(8EI); θ = qL³/(6EI) | Analítica | analítica |
| B-10 | F02 | Viga biapoyada con carga uniforme q | δ_máx = 5qL⁴/(384EI); M_máx = qL²/8 | Analítica | analítica |
| B-11 | F03/F04 | Viga empotrada–apoyada con carga uniforme q | R_apoyo = 3qL/8; M_emp = −qL²/8 (tracciona la fibra superior, ADR-010) | Analítica | analítica |
| B-12 | F03/F04 | Viga continua de dos vanos iguales L con carga uniforme q | Reacciones 3qL/8, 5qL/4, 3qL/8 | Analítica | analítica |
| B-13 | F02/F03/F04 | Brazo en voladizo reforzado con tirante articulado en el extremo, incluida la deformación axil del brazo ([derivación](derivaciones/b13-brazo-tirante.md)) | X = P sen α (L³/3EI) / f₁₁, f₁₁ = sen²α L³/3EI + cos²α L/EA + L_t/E_tA_t; δ = (P − X sen α) L³/3EI; límite EA → ∞: δ = P/(k_b + k_t) | Flexibilidad (analítica) + rigidez (verificación preliminar, error relativo ≤ 4·10⁻¹⁵) + CALFEM (pendiente) | analítica |
| B-14 | F04 | Pórtico de un vano con pilares biempotrados, dintel de rigidez relativa k = (I_b/b)/(I_c/h) y carga horizontal H (H/2 por nudo; pilares axialmente rígidos) | K = (24EI_c/h³)(1 + 6k)/(4 + 6k), es decir, 1 − K/K∞ = 3/(6k + 4); límite I_dintel → ∞: 24EI_c/h³ | Analítica (pendiente-deflexión) | analítica |
| B-15 | F04 | Propiedades de matrices elementales: barra 2D (4×4), viga 2D (4×4), pórtico 2D (6×6) | Simetría; rango 1, 2 y 3; núcleo = modos rígidos | Analítica | analítica |
| B-16 | F04 | Invariancia ante rotación: elemento de barra girado un ángulo arbitrario | Kg = Tᵀ Kl T simétrica y con mismo espectro no nulo | Analítica | analítica |
| B-17 | F05 | Convergencia: barra con carga axial lineal q(x) = q₀x/L y n elementos lineales | Error de energía ∝ h² (pendiente 2 en log–log) | Analítica | analítica |
| B-18 | F05 | Viga con elementos de Hermite y carga uniforme con vector consistente | Desplazamientos y giros nodales exactos | Analítica | analítica |
| B-19 | F04/F05 | Costilla transversal del colector idealizado (modelo E04) | Desplazamientos, esfuerzos, reacciones | Propia frente a CALFEM Python | independiente |
| B-20 | F05 | Modelo integrador del colector (E05) con cargas de la especificación | Sensibilidad de la flecha ante orientación y viento idealizado | Propia; contraste de órdenes de magnitud con datos D-xx | propia |
| B-21 | F04 | Transformación global físico ↔ computacional 2D (ADR-012): X₂D = −z, Y₂D = y | Sistema dextrógiro con normal +x; gravedad (0, −g); girar θ alrededor de +x = giro antihorario θ en 2D; ida y vuelta de desplazamientos (u_X = −u_z, u_Y = u_y, φ = θ_x) | Analítica (identidades vectoriales) | analítica |
| B-22 | F04 | Brazo inclinado α en el plano y–z, empotrado en el eje, con pesos verticales (datos en ADR-012, «Verificación antes de cerrar la decisión»: L = 2,8 m, α = 25°, P = 1200 N en L/2 y L) | Flecha normal por superposición del voladizo; M_emp = −ΣP·d; V = −ΣP·cos α y N = −ΣP·sen α por tramos; salto de V en nudos cargados; equilibrio global de fuerzas y momentos alrededor de +x | Analítica | analítica |
| B-23 | F04 | Mismo brazo con la conectividad invertida (i↔j) | N y V se conservan; M cambia de signo; la fibra traccionada en globales no cambia | Analítica (ADR-012, decisión 4: signo de M y sentido i→j) | analítica |
| B-24 | F04 | Esfuerzos de FIM frente a `beam2s` de CALFEM en elementos inclinados de B-22 | N, V y M iguales sin conversión (ADR-010) | Resultados de CALFEM 3.6 como documentación (ADR-001) | independiente |
| B-25 | F02/F04 | Voladizo inclinado (β = α o π − α, en el sistema 2D de ADR-012) empotrado en el eje, con peso propio q = ρgA y pesos verticales P_k en a_k; datos del brazo de ADR-012 («Verificación antes de cerrar la decisión») y ρ de la especificación §5 (NOR) y g = 9,81 m/s² (HIP) | Superposición de B-05, B-08 y B-09 con la proyección del peso: δ = cos β·[qL⁴/(8EI) + Σ P_k a_k²(3L − a_k)/(6EI)]; ū = −sen β·[qL²/(2EA) + Σ P_k a_k/(EA)]; M_emp = −cos β·[qL²/2 + Σ P_k a_k], V = −cos β·[qL + ΣP_k], N = −sen β·[qL + ΣP_k] (ADR-010); U − U_h exacta. Con α = 25°: q = 308,03 N/m, δ = 2,9976·10⁻³ m, M_emp = −5662,15 N·m | Analítica | analítica |
| B-26 | F05 (N4) | Barra de sección variable A(x) = A₀(1 − c x/L), 0 < c < 1, empotrada en x = 0, con carga P de tracción en x = L; elementos lineales (contrato N4, `contrato-n4.md` §4) | u(L) = −(PL/(E A₀ c)) ln(1 − c); error de u(L) ∝ h² (pendiente 2 ± 0,1) con u_h(L) ≤ u(L); evaluar A en un extremo da pendiente 1 | Analítica | analítica |
| B-27 | F05 (N4) | Voladizo de canto variable h(x) = h₀(1 − c x/L), I(x) = I₀(1 − c x/L)³, con carga P en la punta. **Sintético**: c, h₀ e I₀ son parámetros SIN, sin atribución a La Africana; su incorporación a E05 está pendiente de la decisión D2 (contrato N4 §4) | δ = PL³/(E I₀ c³)·[−ln(1 − c) − c − c²/2] (PTV); Hermite con 3 puntos de Gauss: pendiente 4 ± 0,1 y δ_h ≤ δ; con elementos prismáticos, pendiente 2; con 1 punto, modo espurio detectado | Analítica | analítica |

## Reglas de implementación (Fases 2 y 3)

- Los valores de referencia se generan en Julia y se guardan en
  `data/referencia/*.json` con versión de Julia y de `FIM.jl`, huella
  SHA-256 del generador y del código, fecha declarada por el generador y
  convenios (ADR-002). No llevan el commit, que se obtiene con `git log`.
- Cada ficha científica separa la **consistencia interna** (identidades que
  el motor cumple por construcción) de la **verificación independiente**
  (comparación con soluciones o cálculos que no usan el motor). Lección de
  la revisión de N1.
- Una solución analítica se implementa de forma **independiente** del código
  que verifica: no se reutilizan funciones del motor para calcular la
  referencia.
- Los resultados de CALFEM son documentación (ADR-001, revisión del
  2026-11-28). Se toman de sus salidas publicadas (`tests/example_outputs.py`)
  o los obtiene el equipo docente fuera del curso, con la versión anotada. Se
  guardan como JSON con procedencia, de modo que ni los tests de FIM ni el
  alumnado necesitan MATLAB, Python ni CALFEM.
