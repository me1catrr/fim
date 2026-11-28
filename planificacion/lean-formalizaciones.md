# Catálogo de formalizaciones posibles en Lean 4 + Mathlib (L-xx)

Fase 0 · 2026-11-27 · Estado: `borrador-ia`, pendiente de revisión.
**Nada de este catálogo está implementado ni compilado.** Los nombres de
Mathlib se han localizado en la documentación HTML oficial
(<https://leanprover-community.github.io/mathlib4_docs/>), no comprobados con
el compilador.

## Papel de Lean en FIM

- **Profundización opcional** dentro del apartado 09 «Para profundizar» del
  capítulo correspondiente. No es obligatorio para el alumnado, no computa en
  la carga de trabajo y no se evalúa.
- Objetivo docente: mostrar qué propiedades del cálculo matricial y del MEF
  son **teoremas** (simetría, semidefinición, efecto del contorno, partición
  de la unidad) y cuáles son **hipótesis físicas**.
- Experiencia previa del autor: **LeanLab** (`me1catrr/leanlab`, público,
  MIT, libro Quarto `type: book`; Lean `v4.36.0` y Mathlib `rev = "v4.36.0"`
  según su `lakefile.toml`, consultado en remoto el 2026-11-27; sin copia
  local). Formaliza propiedades de índices y lectura de bytes, no mecánica
  estructural. Su metodología TEST · PROOF · CROSS · BENCH encaja con la
  verificación de FIM y su organización de libro es la más cercana a la de
  FIM. **Referencia, no dependencia.**

## Versiones y entorno (a 27-11-2026)

- Lean 4 estable: v4.36.0; candidata v4.37.0-rc1
  (<https://github.com/leanprover/lean4/releases>).
- Mathlib no publica versiones numeradas propias: etiquetas por versión de
  Lean y diarias `master-AAAA-MM-DD`
  (<https://github.com/leanprover-community/mathlib4/tags>). La API cambia con
  frecuencia (hay lemas deprecados con fecha de noviembre de 2026).
- **Decisión propuesta:** si se implementa, fijar la misma pareja que
  LeanLab (Lean `v4.36.0`, Mathlib `v4.36.0`) en `lean-toolchain` y
  `lakefile.toml`, y no prometer compatibilidad con versiones posteriores.
- Instalación: VS Code + extensión oficial de Lean 4 (instala `elan`);
  proyecto con `lake` y `lake exe cache get` para descargar Mathlib
  precompilado (<https://leanprover-community.github.io/install/project.html>).
- Sin instalación: <https://live.lean-lang.org/>. **Pendiente de verificar**
  que `import Mathlib` funcione allí.

## Catálogo

| ID | Cap. | Enunciado informal | Ingredientes de Mathlib (documentación) | Dificultad | Valor docente | Riesgos |
|:--|:--|:--|:--|:--|:--|:--|
| L-01 | F01 | Si μ > 0, 3λ + 2μ > 0 y ε simétrico no nulo, W = ½λ(tr ε)² + μ ε:ε > 0 | `Matrix.trace`, `Matrix.trace_fin_three`, `Matrix.IsSymm`, `Finset.sum_nonneg`, tácticas `nlinarith` / `linarith` | Media (separar parte esférica y desviadora) | Alto: por qué hacen falta exactamente esas condiciones | ε:ε debe definirse como suma de cuadrados; `nlinarith` puede requerir pistas |
| L-02 | F01 | Si ε es simétrico, σ = λ tr(ε) I + 2μ ε es simétrico | `Matrix.IsSymm.add`, `Matrix.IsSymm.smul`, `Matrix.isSymm_one` | Baja | Medio: primer ejercicio | — |
| L-03 | F03 | Maxwell–Betti algebraico: F simétrica ⇒ f₁·(F f₂) = f₂·(F f₁) | `Matrix.IsSymm.dotProduct_mulVec_comm` | Baja (algebraica) / Alta (deducir la simetría desde la energía) | Alto: separa álgebra e hipótesis física | Circularidad si la simetría se postula: decirlo en el texto |
| L-04 | F04 | Barra 2D local: K = (EA/L)[[1, −1], [−1, 1]] simétrica, semidefinida y con traslación rígida en el núcleo | Notación `!![…]`, `Matrix.posSemidef_vecMulVec_self_star` o `Matrix.posSemidef_conjTranspose_mul_self`, `Matrix.PosSemidef.smul`, `Matrix.mulVec` | Baja–media (K = (EA/L) b bᵀ) | Alto: rigidez como forma cuadrática de energía | Declarar E, A, L > 0 |
| L-05 | F04 | Viga Euler–Bernoulli 4×4: simétrica, semidefinida, núcleo de dimensión 2 | `Matrix.posSemidef_iff_dotProduct_mulVec`, `Matrix.mulVecLin`, `Matrix.ker_mulVecLin_eq_bot_iff` | Media / Alta (dimensión del núcleo) | Alto: modos rígidos = núcleo | Álgebra pesada; adimensionalizar |
| L-06 | F04 | Cambio de ejes: K_g = Tᵀ K_l T conserva simetría y semidefinición (definición si T es invertible) | `Matrix.PosSemidef.conjTranspose_mul_mul_same`, `Matrix.PosDef.conjTranspose_mul_mul_same`, `Matrix.transpose_mul`, `Matrix.conjTranspose_eq_transpose_of_trivial` | Baja | Alto: propiedad general (congruencia) frente a caso particular (rotación) | Mathlib usa ᴴ; convertir a ᵀ sobre ℝ |
| L-07 | F04 | Ensamblaje: K = Σₑ Aₑᵀ Kₑ Aₑ es simétrica y semidefinida si cada Kₑ lo es | `Matrix.posSemidef_sum`, `Matrix.PosSemidef.add`, `Matrix.PosSemidef.conjTranspose_mul_mul_same`, `Matrix.IsSymm.add` | Baja–media | Muy alto: argumento estructural del método de rigidez y del MEF | Tipos de matrices rectangulares Aₑ |
| L-08 | F04 | Contorno: K_ff semidefinida; definida ⇔ K_ff u = 0 implica u = 0; entonces solución única | `Matrix.PosSemidef.submatrix`, `Matrix.PosDef.submatrix`, `Matrix.PosSemidef.posDef_iff_mulVec_injective`, `Matrix.PosDef.det_pos`, `Matrix.PosDef.isUnit` | Media (general) / Alta (estructura concreta) | Muy alto: «apoyos suficientes ⇒ definida positiva» | Instancias de ℝ requeridas por algunos lemas sin verificar |
| L-09 | F04 | Energía nula ⇔ modo rígido: K semidefinida, uᵀKu = 0 ⇔ Ku = 0 | `Matrix.PosSemidef.dotProduct_mulVec_zero_iff` | Baja | Alto: detección de mecanismos por energía | Instancias sin verificar |
| L-10 | F05 | Lagrange: partición de la unidad, Nᵢ(xⱼ) = δᵢⱼ, interpolación nodal y unicidad | `Lagrange.basis`, `Lagrange.sum_basis`, `Lagrange.eval_basis_self`, `Lagrange.eval_basis_of_ne`, `Lagrange.interpolate`, `Lagrange.eq_interpolate` | Baja–media | Alto: la partición de la unidad permite representar el movimiento rígido | API abstracta (`Finset`, cuerpos) |
| L-11 | F05 | Hermite cúbicas: valores y pendientes nodales; H₁ + H₃ = 1 | `Polynomial.derivative`, `Polynomial.eval`. **No existe API de interpolación de Hermite**; `Polynomial.hermite` son los polinomios ortogonales, otra cosa | Media | Medio–alto: prepara la matriz de viga | Confusión de nombres |
| L-12 | F05 | K_barra = ∫₀ᴸ Bᵀ EA B dx = (EA/L)[[1, −1], [−1, 1]] | `intervalIntegral`, `intervalIntegral.integral_const`, `intervalIntegral.integral_const_mul`, `integral_id`, `integral_pow` | Media (componente a componente) | Alto: une energía, funciones de forma y matriz elemental | Integrabilidad si A(x) no es constante |
| L-13 | F04/F05 | Algoritmo: ensamblar con tabla de conectividad produce Σₑ Aₑᵀ Kₑ Aₑ (y hereda L-07) | `Finset.sum`, `Finset.sum_congr`, `Finset.sum_fiberwise`, `Matrix.mul_apply`, `Matrix.posSemidef_sum` | Media–alta | Muy alto: programa correcto por construcción | ℝ no computable: ejemplos ejecutables con ℚ |

Nombres comprobados como **inexistentes** (evitar):
`Matrix.isHermitian_transpose_mul_self` (correcto:
`Matrix.isHermitian_conjTranspose_mul_self`) y `Matrix.dotProduct` (es
`dotProduct`, sin espacio de nombres).

## Priorización propuesta

- **Primer ensayo** (mejor valor/esfuerzo, lemas ya existentes): L-02, L-03,
  L-06, L-07, L-09, L-10.
- **Retos intermedios:** L-01, L-04, L-12, L-13.
- **Proyectos avanzados:** L-05 (dimensión del núcleo), L-08 aplicado a una
  estructura concreta.
- El foco del Plan Maestro (rigidez matricial y MEF) queda cubierto por L-04 a
  L-13.

## Riesgos generales

1. ℝ no es computable: las pruebas valen, pero `#eval` no; usar ℚ para
   ejemplos numéricos ilustrativos.
2. Inestabilidad de la API: fijar versiones.
3. Distancia notacional (ᴴ, `mulVec`, `⬝ᵥ`): incluir un glosario con uᵀKu.
4. Coste de instalación (Mathlib ocupa varios GB): refuerza el carácter
   optativo; ofrecer siempre la lectura del enunciado y la demostración
   informal.
5. Tensores de orden 4: en F01 trabajar con matrices 3×3.

## Material docente de referencia

- *Mathematics in Lean*: <https://leanprover-community.github.io/mathematics_in_lean/>
- *Theorem Proving in Lean 4*: <https://lean-lang.org/theorem_proving_in_lean4/>
- *The Mechanics of Proof* (H. Macbeth): <https://hrmacbeth.github.io/math2001/>
- *Glimpse of Lean* (P. Massot): <https://github.com/PatrickMassot/GlimpseOfLean>
- Índice de la comunidad: <https://leanprover-community.github.io/learn.html>
