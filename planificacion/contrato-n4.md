# Contrato N4 de FIM.jl: integración numérica y convergencia (propuesta)

Estado: **autorizado por el profesor (2026-11-29)** · `borrador-ia`.
Redactada por la línea F05 y acordada con Núcleo (PR #30, commit `8bf24c2`,
2026-11-29); revisada de forma independiente (0 críticos; 5 importantes y 10
menores, aplicados) e integrada aquí por la coordinadora. **El profesor autorizó iniciar N4 con
este contrato y las decisiones del §8 el 2026-11-29.** La autorización cubre
N4; no autoriza el desarrollo completo de F05 ni su publicación. Núcleo decide los nombres definitivos
(ADR-011) y puede proponer cambios; este texto fija lo que F05 necesita, no
cómo se programa.

Comprobación de la coordinadora (a mano): u(L) de B-26; δ de B-27 por el PTV,
δ = PL³/(E I₀ c³)·[−ln(1 − c) − c − c²/2], que tiende a PL³/(3EI₀) cuando
c → 0; U de B-17 = q₀²L³/(15EA); y f̄ de la carga triangular en Hermite.

Referencias: guion de F05 (`chapters/f05-proyecto/guion.md`, §3 y §3.1),
`benchmarks.md` (B-05, B-09–B-12, B-17, B-18, B-25), ADR-001, 002, 009, 010,
011 y 012, `estudio-calfem-y-referencias.md` §4.

## 1. Objetivo

Que F05 pueda mostrar con `FIM.jl` que **K**ₑ y **f**ₑ se obtienen por
integración de funciones de forma, que se recuperan las matrices de F04
cuando la sección es constante y que el método converge, con la tasa
esperada, cuando no hay solución elemental exacta (sección variable). Es
la base de la práctica 6.2–6.3, del trabajo posterior (Gauss–Legendre,
convergencia aplicada) y del modelo E05.

## 2. Convenios (sin novedades)

- **Unidades:** SI coherente (N, m, Pa, rad). Ninguna función mezcla
  unidades.
- **Ejes:** local de barra x̄ de i a j, ȳ = x̄ girado +90° (ADR-012);
  todas las funciones de forma reciben la **coordenada local x̄ ∈ [0, L]**
  y L, y se integran con `integrar_gauss(g, 0, L; n)`. La coordenada
  natural ξ ∈ [−1, 1] (x̄ = L(1 + ξ)/2, jacobiano L/2) solo aparece dentro
  de `puntos_gauss_legendre` e `integrar_gauss` (propuesta de Núcleo,
  2026-11-29). En el texto se usa s = x̄/L para escribir Hermite.
- **Grados de libertad locales:** barra (ū_i, ū_j); viga (v̄_i, φ_i, v̄_j,
  φ_j) con φ = dv̄/dx̄ (giro antihorario positivo); pórtico 2D
  (ū_i, v̄_i, φ_i, ū_j, v̄_j, φ_j), el orden de `rigidez_local_viga2d`.
- **Esfuerzos:** ADR-010 (N a tracción; M positivo si tracciona ȳ < 0;
  dM/dx̄ = −V). Las cargas repartidas, por unidad de longitud y en ejes
  locales, como `eq` en CALFEM.
- **Paso a globales:** el de N2, `Tᵀ K̄ T` y `Tᵀ f̄`, sin funciones nuevas.

## 3. Funciones que F05 necesita

Nombres orientativos en `snake_case`, sin tildes (ADR-011). Funciones
puras; el alumnado completa versiones de clase de 3.2–3.4.

| # | Función propuesta | Devuelve | Notas |
|:--|:--|:--|:--|
| 3.1 | `puntos_gauss_legendre(n)` | `(ξ, w)` en [−1, 1] | n = 1–5, todos con **forma cerrada** (sin tablas): n = 4, ξ = ±√(3/7 ∓ (2/7)√(6/5)) con w = (18 ± √30)/36; n = 5, ξ = 0 (w = 128/225) y ±(1/3)√(5 ∓ 2√(10/7)) con w = (322 ± 13√70)/900. Error razonado si n está fuera de rango. Exacta para grado ≤ 2n − 1 |
| 3.2 | `integrar_gauss(g, a, b; n)` | ∫ₐᵇ g dx | Único integrador; lo usan por dentro 3.5–3.7. Cambio de variable con jacobiano (b − a)/2; admite g escalar o matricial |
| 3.3 | `funciones_forma_barra(x̄, L)` y `derivadas_forma_barra(x̄, L)` | **N** (1×2), **B** = d**N**/dx̄ (1×2) | N₁ = 1 − x̄/L, N₂ = x̄/L; **B** = [−1, 1]/L |
| 3.4 | `funciones_forma_hermite(x̄, L)` y `curvatura_forma_hermite(x̄, L)` | **H** (1×4), **B** = d²**H**/dx̄² (1×4) | H₁ = 1 − 3s² + 2s³, H₂ = L(s − 2s² + s³), H₃ = 3s² − 2s³, H₄ = L(−s² + s³) |
| 3.5 | `rigidez_local_barra2d_integrada(E, A, L; n_gauss)` | K̄ (4×4), como `rigidez_local_barra2d` | A número o función A(x̄), distinguidos por tipo (el caso lineal es solo un ejemplo con una clausura en la documentación); ∫ **B**ᵀ E A **B** dx̄ (bloque axil 2×2) expandido a los 4 gdl locales de N2; se pasa a globales con `transformacion_barra2d` |
| 3.6 | `rigidez_local_viga2d_integrada(E, A, I, L; n_gauss)` | K̄ (6×6), como `rigidez_local_viga2d` | A e I número o función; parte axil (3.5) y de flexión ∫ **B**ᵀ E I **B** dx̄ |
| 3.7 | Extensión de `cargas_nodales_equivalentes_barra2d` y `cargas_nodales_equivalentes_viga2d` (N2) para que `qx`, `qy` admitan una función de x̄, con `n_gauss` | f̄ en el mismo formato que hoy (4 y 6, devueltos en el sistema computacional 2D) | Una sola implementación (ADR-011), sin funciones paralelas. Grado del integrando: barra N lineal × q lineal = 2 (n_gauss ≥ 2); Hermite × q lineal = 4 (n_gauss ≥ 3) |
| 3.8 | `energia_deformacion(K, u)` | ½ uᵀ K u | Para I2, B-17 y la convergencia aplicada. El error U_ref − U_h es una resta y no necesita función propia |
| 3.9 | `pendiente_convergencia(h, e)` | `(pendiente, residuo)` del ajuste por mínimos cuadrados en log–log | En `src/verificacion.jl`, exportada. Exige ≥ 3 puntos y h, e > 0; se aplica a los refinamientos de la rama asintótica que indique el llamante |

Notación: `n_el` es el número de elementos de la malla y `n_gauss` el de
puntos de Gauss. Correspondencia con CALFEM (ADR-011): no hay equivalente
directo de 3.1–3.9; CALFEM integra numéricamente en sus elementos 2D
(`plante`, `flw2te`) y para vigas usa expresiones cerradas (`beam2e` con
`eq` uniforme). Se anota así en la tabla de correspondencia.

Con sección y carga constantes, 3.5–3.7 deben coincidir con
`rigidez_local_barra2d`, `rigidez_local_viga2d` y
`cargas_nodales_equivalentes_*` de N2, comparando en un elemento
horizontal (ex = [0, L], ey = [0, 0], con T = I, de modo que locales y
globales coinciden): es un test de **consistencia interna**, no una
verificación independiente.

## 4. Benchmarks de contraste

Para cada uno se separa la consistencia interna (CI) de la verificación
independiente (VI), como exige `benchmarks.md`. Las referencias
analíticas se implementan sin usar las funciones que verifican.

| ID | Caso | Referencia | Magnitudes de control | Tipo |
|:--|:--|:--|:--|:--|
| G-1 | Gauss–Legendre: ∫₋₁¹ ξᵏ dξ = 2/(k + 1) (k par), 0 (k impar) | Analítica | Exacta para k ≤ 2n − 1 con n = 1–5; **no** exacta para k = 2n (error conocido, prueba de que el test discrimina); simetría exacta de nodos y pesos; Σwᵢ = 2. Las formas cerradas de 3.1 quedan verificadas por el propio G-1, sin fuente tabulada | VI |
| G-2 | Funciones de forma | Analítica | Nᵢ(ξⱼ) = δᵢⱼ; ΣNᵢ = 1; H₁ + H₃ = 1; H₂ = H₄ = 0 en s = 0 y s = 1; dH₂/dx̄ = 1 en s = 0 y dH₄/dx̄ = 1 en s = 1 (las demás derivadas nodales, nulas); giro rígido: L·H₃ + H₂ + H₄ = x̄; modos rígidos en el núcleo de K̄ | VI |
| G-3 | **K**ₑ y **f**ₑ integrados con sección y carga constantes | N2 (`rigidez_local_*`, `cargas_nodales_equivalentes_*`) | Igualdad componente a componente; además, viga con carga triangular q₀x̄/L según +ȳ: f̄ = q₀L(3/20, L/30, 7/20, −L/20) en (v̄_i, φ_i, v̄_j, φ_j), con n_gauss = 3 (integrando de grado 4); con n_gauss = 2 debe **fallar** con el error conocido | CI (N2) + VI (carga triangular) |
| B-17 | Barra empotrada–libre, EA constante, q(x) = q₀x/L, n_el elementos lineales, vector consistente con n_gauss ≥ 2 | Analítica: u(x) = q₀(L²x/2 − x³/6)/(EA L); U = q₀²L³/(15EA) | Desplazamientos nodales exactos (todo n_el); U − U_h ∝ h², pendiente 2 ± 0,1 | VI |
| B-26 | **Barra de sección variable**: A(x) = A₀(1 − c x/L), 0 < c < 1, empotrada en x = 0, carga P > 0 según +x̄ (tracción) en x = L | Analítica: u(L) = −(PL/(E A₀ c)) ln(1 − c); U = ½ P u(L) | Error de u(L) con elementos lineales e integración exacta (1 punto basta: **B** constante y A lineal) ∝ h², pendiente 2 ± 0,1; u_h(L) ≤ u(L) (el MEF es más rígido). Mismo resultado con elementos prismáticos de A en el centro (coinciden en este caso: buen punto docente). B-26 **no** discrimina el número de puntos; sí lo hace evaluar A en un extremo (pendiente 1). La discriminación de la cuadratura queda a G-1 y B-27(c) | VI |
| B-27 | **Voladizo de canto variable** (brazo docente de E05, sujeto a la decisión D2 del guion; c, h₀ e I₀ son **parámetros sintéticos**, sin atribución a La Africana): sección rectangular de ancho constante y canto h(x) = h₀(1 − c x/L), I(x) = I₀(1 − c x/L)³; empotrado en x = 0, carga P (según −ȳ) en x = L, de modo que v̄(L) = −δ | Analítica por el PTV: δ = (PL³/(E I₀)) · [−ln(1 − c)/c − 1 − c/2]/c²; M(x) = −P(L − x) y V = −P (ADR-010); U = ½ P δ | (a) Hermite con Gauss de 3 puntos (integrando de grado 5, exacto): error de δ ∝ h⁴, pendiente 4 ± 0,1 en la rama asintótica, con δ_h ≤ δ (δ − δ_h = 2(U − U_h)/P ≥ 0); (b) elementos prismáticos con I en el centro: pendiente 2 ± 0,1; (c) con 2 puntos de Gauss la cuadratura perturba la flexibilidad en O(h⁴), del mismo orden que la discretización: **se conserva** la pendiente 4 y cambia la constante (la desigualdad δ_h ≤ δ ya no está garantizada); con 1 punto, B(½) = [0, −1/L, 0, 1/L]: la parte de flexión de K̄ tiene rango 1 en lugar de 2 (modo espurio φ_i = φ_j). Se comprueba el rango de K̄ (6×6) en el elemento y, en el modelo ensamblado, que `diagnosticar_rigidez`/`resolver` lo detecta (en un voladizo horizontal sale como gdl sin rigidez; repetir con elementos inclinados para forzar la vía de autovalores) | VI |
| B-25 | Voladizo inclinado con peso propio (N3) | Ya implementado en el PR #36 | Se reutiliza para el salto de energía exacto U − ½**f**ᵀ**u** | VI (N3) |

**Comprobación previa de la línea F05** (cálculo desechable en Python puro,
fuera del repositorio, 2026-11-29; con E = 2,1·10¹¹ Pa, L = 2 m,
A₀ = 4·10⁻³ m², I₀ = 2·10⁻⁵ m⁴, P = 1000 N y c = 0,5): la fórmula de B-27
coincide con la integración de Simpson (20 000 intervalos) hasta la
precisión mostrada. Pendientes observadas: B-26, 1,95 → 2,00 (n = 2…32);
B-27(a), 2,59 → 3,96 (n = 1…16, asintótica desde n ≈ 8); B-27(b), 2,01 →
2,01; B-27(c) con 2 puntos, 2,84 → 3,97 (una hipótesis inicial de este
documento, que la pendiente caería, resultó falsa y se ha corregido).
**No es una verificación de FIM.jl**: solo indica que los valores
esperados son razonables. Núcleo debe repetirlo con su implementación.

Opcional de N4: B-27 con el peso propio ρgA(x̄) como carga repartida, para
probar 3.7 con carga variable (integrando de grado 4 en Hermite con A
lineal: 3 puntos).

## 5. Tolerancias (justificadas)

| Comparación | Tolerancia propuesta | Justificación |
|:--|:--|:--|
| Gauss sobre monomios (G-1), funciones de forma (G-2) | rtol = 64·eps, atol = 64·eps | Magnitudes O(1); la potencia ξᵏ amplifica el error de los nodos ≈ k veces (k ≤ 10 con n = 5) y se suman ≤ 5 términos: cota ≈ k·eps·Σwᵢ ≤ 20·eps, con margen |
| **K**ₑ, **f**ₑ integrados frente a N2 (G-3) | rtol = 64·eps; atol escalado por componente, 64·eps·√(K̄ᵢᵢ K̄ⱼⱼ) | Integrando polinómico exacto; los bloques tienen unidades distintas (N/m, N, N·m), por eso no se usa una escala única |
| Desplazamientos nodales exactos (B-17) | rtol = `rtol_resolucion(κ)` de N2; atol = `rtol_resolucion(κ)`·q₀L²/EA | Error de una resolución estable ≲ κ·eps (criterio de `benchmarks.md`) |
| Referencias analíticas con logaritmo (B-26, B-27) | Usar `log1p(-c)` y fijar c = 0,5 en el test | En B-27 el corchete es O(c²) y la cancelación amplifica el redondeo ≈ 3/c² veces (≈ 75·eps con c = 0,2; ≈ 12·eps con c = 0,5): inocuo frente a errores de convergencia ≥ 10⁻⁶. La rama asintótica solo se ha observado con c = 0,5. Para c pequeño, la serie 1/3 + c/4 + c²/5 + … |
| Pendientes de convergencia | ± 0,1 (criterio de `benchmarks.md`) | Ajuste por mínimos cuadrados en la rama asintótica; el mayor refinamiento debe dejar el error ≥ 10³ · rtol_resolucion(κ) · \|δ\|, para no medir redondeo; al menos 3 refinamientos en la rama asintótica; κ se guarda por malla en el JSON |
| Reproducibilidad del JSON | La de `comprobar_referencias.jl`, con el κ declarado ampliado por la cancelación δ/(δ − δ_h) en las mallas finas | Otra cosa: no sustituye a las anteriores. Sin esa ampliación, los errores pequeños de las mallas finas pueden diferir entre plataformas |

## 6. JSON que produce

En `data/referencia/`, con el escritor de N0 (versión de Julia y de
`FIM.jl`, huellas SHA-256, fecha declarada por el generador, convenios),
uno por benchmark y con generador `code/julia/referencia/generar_bNN.jl`:

- `b17.json`: datos, u nodales (FIM y analítica), U, U_h y κ por n_el,
  h, U − U_h y pendiente ajustada.
- `b26.json` y `b27.json`: datos (clase SIN para c y las dimensiones),
  δ o u(L) analítica, δ_h (o u_h), U_h y κ por n_el y por variante (Gauss exacto,
  prismático, subintegrado), errores y pendientes.
- `g01.json` o un bloque `gauss` dentro de `b17.json` (lo decide Núcleo):
  puntos, pesos y errores sobre monomios. Sirve al interactivo I2 y a la
  figura F05-05 sin ejecutar Julia en el render (ADR-002).

El capítulo F05 escribirá después su `f05.json` (con `generar_f05.jl`) a
partir de estas funciones; no forma parte de N4.

## 7. Qué NO entra en N4

- `geometria_colector`, secciones, masas y centro de gravedad: son N3
  (PR #36).
- El modelo E05 del colector y B-19/B-20: los construye F05 cuando N3 y N4
  estén fusionados.
- Viga de Timoshenko, triángulo CST, elementos 2D/3D, matrices de masa,
  dinámica, pandeo y no linealidad: «Para profundizar» o fuera del curso.
- Matrices dispersas, reordenación o solvers iterativos.
- Ferrite.jl, Gridap.jl o cualquier otra dependencia nueva: son referencia,
  no dependencia (ADR-001, ADR-009).
- Integración adaptativa o de orden arbitrario: n ≤ 5 basta.
- Cambios de firma en las funciones de N2.
- Esfuerzos internos con cargas repartidas que son función: `esfuerzos_viga2d`
  y `esfuerzos_barra2d` solo suman la solución particular de la carga
  uniforme. Con q(x̄) función, N4 da **solo valores nodales** y esas
  funciones deben lanzar un error claro si se les pide más.
- Código, figuras o texto del capítulo F05.

## 8. Cuestiones resueltas con Núcleo (2026-11-29)

1. **Numeración:** B-26 y B-27, dados de alta en `benchmarks.md`. B-27 es
   un benchmark sintético; su incorporación a E05 sigue pendiente de D2.
2. **A(x̄) e I(x̄):** número o función, distinguidos por tipo; sin API
   específica para la variación lineal.
3. **Integrador:** un único `integrar_gauss` genérico, usado por dentro de
   las funciones `*_integrada` y de la extensión de las cargas.
4. **`pendiente_convergencia`:** en `src/verificacion.jl`, exportada,
   con validación de entradas y devolución del residuo.
5. **Nombres:** `rigidez_local_*_integrada` como función aparte, porque el
   contraste entre la forma cerrada y la integrada es docente y lo vigila
   G-3; las cargas extienden las funciones de N2.

Núcleo ha comprobado por su cuenta B-17, B-26, la carga triangular de G-3,
el modo espurio con 1 punto y la fórmula de B-27 frente a Simpson
(diferencia de 1,4·10⁻¹⁵ con c = 0,5) y frente a la serie (2·10⁻¹⁰ con
c = 10⁻³, coherente con la cancelación 3/c²). La línea F05 ha comprobado
las formas cerradas de Gauss para n = 4 y 5: exactas hasta el grado 2n − 1
(error ≤ 1,2·10⁻¹⁶) y con error conocido en el grado 2n.
