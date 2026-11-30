# Matrices elementales de barra articulada y de viga-pórtico planas.
#
# Formulación estándar del cálculo matricial (Euler–Bernoulli con axil),
# implementada desde las ecuaciones; CALFEM (`bar2e`, `beam2e`) se ha leído
# como documentación (ADR-001) y la correspondencia está en ADR-011.
#
# Sistemas de referencia (ADR-012):
# - las coordenadas nodales `ex = [X_i, X_j]`, `ey = [Y_i, Y_j]` están en el
#   sistema computacional 2D (X₂D = −z, Y₂D = y);
# - el eje local x̄ va de i a j e ȳ es x̄ girado +90° (ADR-010);
# - grados de libertad por nodo: (u_X, u_Y) en la barra y (u_X, u_Y, φ) en
#   la viga, con φ antihorario positivo (φ = θ_x).

using LinearAlgebra

function _positivo(nombre, valor)
    (valor isa Real && isfinite(valor) && valor > 0) ||
        throw(ArgumentError("$nombre debe ser un número real positivo y finito (recibido: $valor)"))
    return Float64(valor)
end

# Simetría exacta: (K + Kᵀ)/2 elimina las asimetrías de redondeo (del orden
# de eps) que produce el producto Tᵀ K̄ T. La suma es conmutativa en coma
# flotante, así que el resultado es simétrico bit a bit.
_simetrizar(K) = (K + transpose(K)) / 2

"""
    geometria_barra2d(ex, ey) -> (L, c, s)

Longitud `L` [m] y cosenos directores `c = cos β`, `s = sen β` del eje local
x̄ (de i a j) respecto de X₂D, para un elemento de nodos
i = (`ex[1]`, `ey[1]`) y j = (`ex[2]`, `ey[2]`) en el sistema computacional
2D (ADR-012).

Lanza `ArgumentError` si los nodos coinciden (L = 0) o las coordenadas no
son finitas.
"""
function geometria_barra2d(ex, ey)
    (length(ex) == 2 && length(ey) == 2) ||
        throw(DimensionMismatch("ex y ey deben tener 2 componentes (nodos i y j)"))
    dx = Float64(ex[2] - ex[1])
    dy = Float64(ey[2] - ey[1])
    L = hypot(dx, dy)
    (isfinite(L) && L > 0) ||
        throw(ArgumentError("elemento degenerado: los nodos i = ($(ex[1]), $(ey[1])) y j = ($(ex[2]), $(ey[2])) coinciden o no son finitos"))
    return (L, dx / L, dy / L)
end

"""
    transformacion_barra2d(ex, ey) -> T::Matrix{Float64}  (4×4)

Matriz de transformación de globales (sistema 2D) a locales de una barra
plana: ū = T u, con u = (u_Xi, u_Yi, u_Xj, u_Yj) y
ū = (ū_i, v̄_i, ū_j, v̄_j) según (x̄, ȳ).

    T = [ c  s  0  0
         -s  c  0  0
          0  0  c  s
          0  0 -s  c ]

T es ortogonal (T⁻¹ = Tᵀ), así que las fuerzas se transforman igual:
f̄ = T f y f = Tᵀ f̄. Equivale a la matriz `G` interna de CALFEM ampliada a
las componentes transversales.
"""
function transformacion_barra2d(ex, ey)
    _, c, s = geometria_barra2d(ex, ey)
    return [ c  s  0.0 0.0
            -s  c  0.0 0.0
             0.0 0.0  c  s
             0.0 0.0 -s  c]
end

"""
    transformacion_viga2d(ex, ey) -> T::Matrix{Float64}  (6×6)

Transformación de globales a locales del elemento viga-pórtico plano:
ū = T u, con u = (u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j). El giro no cambia
(φ̄ = φ), porque los dos sistemas comparten el eje perpendicular al plano
(+x físico, ADR-012). T es ortogonal.
"""
function transformacion_viga2d(ex, ey)
    _, c, s = geometria_barra2d(ex, ey)
    R = [c s 0.0; -s c 0.0; 0.0 0.0 1.0]
    T = zeros(6, 6)
    T[1:3, 1:3] = R
    T[4:6, 4:6] = R
    return T
end

"""
    rigidez_local_barra2d(E, A, L) -> K̄::Matrix{Float64}  (4×4)

Rigidez de una barra articulada en ejes locales, con los grados de libertad
(ū_i, v̄_i, ū_j, v̄_j). Solo trabaja a axil: las filas y columnas de v̄ son
nulas.

- `E` [Pa], `A` [m²], `L` [m]; K̄ en N/m.
- Hipótesis: pequeños desplazamientos, material elástico lineal, sección
  constante, sin cargas en el vano.
"""
function rigidez_local_barra2d(E, A, L)
    k = _positivo("E", E) * _positivo("A", A) / _positivo("L", L)
    return [ k  0.0 -k  0.0
            0.0 0.0 0.0 0.0
            -k  0.0  k  0.0
            0.0 0.0 0.0 0.0]
end

"""
    rigidez_barra2d(ex, ey; E, A) -> Ke::Matrix{Float64}  (4×4)

Matriz de rigidez de una barra articulada plana en el sistema
computacional 2D (ADR-012): Ke = Tᵀ K̄ T, con
K̄ = [`rigidez_local_barra2d`](@ref) y T = [`transformacion_barra2d`](@ref).

# Argumentos

- `ex = [X_i, X_j]`, `ey = [Y_i, Y_j]`: coordenadas nodales [m].
- `E` [Pa], `A` [m²], como palabras clave para no confundirlas.

# Resultado

Ke [N/m], simétrica, semidefinida positiva y de rango 1. Grados de libertad
(u_Xi, u_Yi, u_Xj, u_Yj), positivos según X₂D e Y₂D. Su núcleo tiene
dimensión 3: los tres movimientos de sólido rígido del plano (dos
traslaciones y el giro infinitesimal, que en una barra aislada equivale a
desplazar un nudo respecto del otro perpendicularmente a su eje). Por eso un
nudo al que solo llega una barra articulada no está fijado en la dirección
perpendicular a ella.

Correspondencia con CALFEM: `bar2e(ex, ey, [E A])` (ADR-011).
"""
function rigidez_barra2d(ex, ey; E, A)
    L, _, _ = geometria_barra2d(ex, ey)
    T = transformacion_barra2d(ex, ey)
    return _simetrizar(transpose(T) * rigidez_local_barra2d(E, A, L) * T)
end

"""
    rigidez_local_viga2d(E, A, I, L) -> K̄::Matrix{Float64}  (6×6)

Rigidez del elemento viga-pórtico plano (Euler–Bernoulli con axil) en
ejes locales, con grados de libertad (ū_i, v̄_i, φ_i, ū_j, v̄_j, φ_j):

    EA/L ⋅ [1 −1; −1 1]                                   en (ū_i, ū_j)
    EI/L³ ⋅ [12 6L −12 6L; 6L 4L² −6L 2L²;
             −12 −6L 12 −6L; 6L 2L² −6L 4L²]              en (v̄_i, φ_i, v̄_j, φ_j)

- `E` [Pa], `A` [m²], `I` [m⁴] (inercia respecto del eje perpendicular al
  plano), `L` [m].
- Unidades de K̄: N/m (traslación–traslación), N (traslación–giro) y
  N·m/rad (giro–giro).
- Hipótesis: pequeños desplazamientos, elástico lineal, sección constante,
  sin deformación por cortante, axil y flexión desacoplados, sin cargas en
  el vano.
"""
function rigidez_local_viga2d(E, A, I, L)
    E = _positivo("E", E); A = _positivo("A", A)
    I = _positivo("I", I); L = _positivo("L", L)
    a = E * A / L
    b = 12 * E * I / L^3
    c = 6 * E * I / L^2
    d = 4 * E * I / L
    e = 2 * E * I / L
    return [ a  0.0 0.0  -a  0.0 0.0
            0.0  b   c  0.0  -b   c
            0.0  c   d  0.0  -c   e
            -a  0.0 0.0   a  0.0 0.0
            0.0 -b  -c  0.0   b  -c
            0.0  c   e  0.0  -c   d]
end

"""
    rigidez_viga2d(ex, ey; E, A, I) -> Ke::Matrix{Float64}  (6×6)

Matriz de rigidez del elemento viga-pórtico plano (axil + flexión) en el
sistema computacional 2D (ADR-012): Ke = Tᵀ K̄ T, con
K̄ = [`rigidez_local_viga2d`](@ref) y T = [`transformacion_viga2d`](@ref).

# Argumentos

- `ex = [X_i, X_j]`, `ey = [Y_i, Y_j]`: coordenadas nodales [m].
- `E` [Pa], `A` [m²], `I` [m⁴], como palabras clave.

# Resultado

Ke, simétrica, semidefinida positiva y de rango 3. Grados de libertad
(u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j): traslaciones según X₂D e Y₂D [m] y giros
antihorarios [rad]. Su núcleo son los tres movimientos de sólido rígido del
plano.

Correspondencia con CALFEM: `beam2e(ex, ey, [E A I])` (ADR-011).
"""
function rigidez_viga2d(ex, ey; E, A, I)
    L, _, _ = geometria_barra2d(ex, ey)
    T = transformacion_viga2d(ex, ey)
    return _simetrizar(transpose(T) * rigidez_local_viga2d(E, A, I, L) * T)
end

"""
    rigidez_muelle(k) -> Ke::Matrix{Float64}  (2×2)

Rigidez de un muelle lineal de constante `k > 0` entre dos grados de
libertad (i, j) de la misma naturaleza: traslaciones colineales (k en N/m)
o giros alrededor del mismo eje (k en N·m/rad).

Hipótesis: muelle lineal, sin masa, de longitud irrelevante (solo cuenta el
desplazamiento relativo u_j − u_i, según el sentido i → j).
`k = 0` se rechaza (`ArgumentError`): un muelle nulo no aporta rigidez y
dejaría el grado de libertad sin restringir sin avisar; para quitarlo, no se
ensambla.

    Ke = k ⋅ [ 1 −1
              −1  1 ]

Para un muelle a tierra en un solo grado de libertad basta con ensamblar
`fill(k, 1, 1)` (por ejemplo, el muelle de giro k_φ).

Correspondencia con CALFEM: `spring1e(k)` (ADR-011).
"""
function rigidez_muelle(k)
    k = _positivo("k", k)
    return [k -k; -k k]
end

"""
    fuerza_muelle(k, ue) -> N::Float64

Esfuerzo del muelle a partir de los desplazamientos de sus extremos
`ue = (u_i, u_j)`: N = k (u_j − u_i), según el sentido i → j.

- Muelle de traslación: fuerza en N, positiva si el muelle se alarga
  (tracción, convenio de ADR-010).
- Muelle de giro: momento en N·m, positivo si el extremo j gira más que el i
  en sentido antihorario («tracción» no tiene sentido en un giro).

Exige k > 0, como [`rigidez_muelle`](@ref).

Correspondencia con CALFEM: `spring1s(k, ed)` (ADR-011).
"""
function fuerza_muelle(k, ue)
    length(ue) == 2 || throw(DimensionMismatch("ue debe tener 2 componentes (u_i, u_j)"))
    return _positivo("k", k) * (ue[2] - ue[1])
end

"""
    cargas_nodales_equivalentes_barra2d(ex, ey; qx) -> fe::Vector{Float64}  (4)

Cargas nodales equivalentes (consistentes) de una carga axial uniforme `qx`
[N/m, fuerza por unidad de longitud del elemento] en una barra articulada
plana prismática, positiva según el eje local x̄ (de i a j). Resultado en N. En ejes locales, f̄e = (qx L/2, 0, qx L/2, 0); el resultado está en el
sistema computacional 2D: fe = Tᵀ f̄e (ADR-012). Con elementos lineales, los
desplazamientos nodales resultantes son exactos (B-05).

`qx` puede ser también una **función de x̄** [N/m] (N4): entonces
f̄e = ∫₀ᴸ Nᵀ qx(x̄) dx̄ con las funciones de forma lineales y
`integrar_gauss` de `n_gauss` puntos (exacto si qx es un polinomio de
grado ≤ 2·n_gauss − 2; con qx lineal basta n_gauss = 2). Con qx número
se usa la expresión cerrada (y `n_gauss` no interviene).

Correspondencia con CALFEM: `fe` de `bar2e(ex, ey, ep, eq)` (ADR-011).
"""
function cargas_nodales_equivalentes_barra2d(ex, ey; qx, n_gauss::Integer = 3)
    L, _, _ = geometria_barra2d(ex, ey)
    if qx isa Real
        q = Float64(qx)
        isfinite(q) || throw(ArgumentError("qx debe ser finita"))
        return transpose(transformacion_barra2d(ex, ey)) * [q * L / 2, 0.0, q * L / 2, 0.0]
    end
    fa = integrar_gauss(x -> vec(funciones_forma_barra(x, L)) .* _carga("qx", qx, x), 0.0, L; n = n_gauss)
    return transpose(transformacion_barra2d(ex, ey)) * [fa[1], 0.0, fa[2], 0.0]
end

# Valor de una carga repartida que es función de x̄ (comprobado finito).
function _carga(nombre, q, x)
    applicable(q, x) || throw(ArgumentError("$nombre debe ser un número o una función de x̄"))
    v = q(x)
    (v isa Real && isfinite(v)) || throw(ArgumentError("$nombre(x̄ = $x) = $v: debe ser real y finita"))
    return Float64(v)
end

"""
    cargas_nodales_equivalentes_viga2d(ex, ey; qx = 0, qy = 0) -> fe::Vector{Float64}  (6)

Cargas nodales equivalentes (consistentes) de cargas uniformes en un
elemento viga-pórtico plano prismático (Euler–Bernoulli): `qx` [N/m] según
el eje local x̄ (axil) y `qy` [N/m] según ȳ (transversal), ambas por unidad
de longitud del elemento y en **ejes locales** (como `eq` en CALFEM).
Resultado: fuerzas en N y momentos en N·m, positivos según X₂D, Y₂D y el
giro antihorario.
En ejes locales:

    f̄e = (qx L/2, qy L/2, qy L²/12, qx L/2, qy L/2, −qy L²/12)

y el resultado está en el sistema computacional 2D: fe = Tᵀ f̄e (los
momentos no cambian con el giro). Son las reacciones de empotramiento
perfecto cambiadas de signo: con qy < 0 (carga hacia −ȳ), el momento en i es
horario (fe[3] < 0) y en j antihorario (fe[6] > 0). Con elementos de
Hermite y carga uniforme, los desplazamientos nodales resultantes son
exactos (B-09 a B-12). Una carga vertical en globales (por ejemplo, el peso)
debe proyectarse antes sobre x̄ e ȳ.

`qx` y `qy` pueden ser también **funciones de x̄** [N/m] (N4): entonces
f̄e = ∫₀ᴸ [N; H]ᵀ q(x̄) dx̄ con funciones lineales (axil) y de Hermite
(transversal) y `integrar_gauss` de `n_gauss` puntos. Es exacto si el
integrando (forma × carga) es un polinomio de grado ≤ 2·n_gauss − 1:
Hermite (cúbica) × carga lineal = grado 4, n_gauss ≥ 3. Con cargas número
se usa la expresión cerrada (y `n_gauss` no interviene). Con cargas que son
función, FIM.jl da solo **desplazamientos nodales** (y reacciones):
`esfuerzos_viga2d` no admite esas cargas (contrato N4 §7). Los esfuerzos
en los extremos salen de las acciones de extremo (acciones nodales locales)
S̄ = K̄ū − f̄ con la conversión de ADR-010: N(0) = −S̄₁, V(0) = −S̄₂,
M(0) = −S̄₃; N(L) = S̄₄, V(L) = S̄₅, M(L) = S̄₆. No llame a `esfuerzos_*`
omitiendo la carga: sin la solución particular, M y V salen erróneos
incluso en los nudos.

Correspondencia con CALFEM: `fe` de `beam2e(ex, ey, ep, eq)` (ADR-011).
"""
function cargas_nodales_equivalentes_viga2d(ex, ey; qx = 0.0, qy = 0.0, n_gauss::Integer = 3)
    L, _, _ = geometria_barra2d(ex, ey)
    if qx isa Real && qy isa Real
        px, py = Float64(qx), Float64(qy)
        (isfinite(px) && isfinite(py)) || throw(ArgumentError("qx y qy deben ser finitas"))
        fl = [px * L / 2, py * L / 2, py * L^2 / 12, px * L / 2, py * L / 2, -py * L^2 / 12]
        return transpose(transformacion_viga2d(ex, ey)) * fl
    end
    for (nombre, q) in (("qx", qx), ("qy", qy))           # la que sea número, también finita (H12)
        q isa Real && !isfinite(q) && throw(ArgumentError("$nombre debe ser finita"))
    end
    cx(x) = qx isa Real ? Float64(qx) : _carga("qx", qx, x)
    cy(x) = qy isa Real ? Float64(qy) : _carga("qy", qy, x)
    fa = integrar_gauss(x -> vec(funciones_forma_barra(x, L)) .* cx(x), 0.0, L; n = n_gauss)
    ft = integrar_gauss(x -> vec(funciones_forma_hermite(x, L)) .* cy(x), 0.0, L; n = n_gauss)
    fl = [fa[1], ft[1], ft[2], fa[2], ft[3], ft[4]]
    return transpose(transformacion_viga2d(ex, ey)) * fl
end

"""
    gravedad_local(ex, ey; q) -> (qx, qy)

Componentes en **ejes locales** (x̄, ȳ) de una carga vertical uniforme
dirigida hacia abajo, de valor `q` ≥ 0 [N/m] por unidad de longitud del
elemento (por ejemplo, el peso propio q = ρ g A). En el sistema
computacional 2D la carga es (0, −q), porque la gravedad física
(0, −g, 0) es (0, −g) en 2D (ADR-012). Con β el ángulo de x̄ respecto de
X₂D (de i a j):

    qx = −q sen β,   qy = −q cos β

(proyecciones de (0, −q) sobre x̄ = (cos β, sen β) e ȳ = (−sen β, cos β)).

Comprobaciones inmediatas: en un elemento horizontal de i a j, (0, −q); en
un brazo ascendente (sen β > 0) el peso tiene componente axial hacia i
(qx < 0); en uno descendente, hacia j; en una barra vertical ascendente,
(−q, 0), solo axil.

Su resultado se pasa como `qx`, `qy` a
[`cargas_nodales_equivalentes_viga2d`](@ref) y a
[`esfuerzos_viga2d`](@ref) (o `qx` a las funciones de barra articulada).
Si la carga está dada por unidad de longitud **proyectada en horizontal**
(nieve, por ejemplo), multiplíquese antes por |cos β|: esta función no lo
hace.
"""
function gravedad_local(ex, ey; q)
    _, c, s = geometria_barra2d(ex, ey)
    w = Float64(q)
    (isfinite(w) && w >= 0) || throw(ArgumentError("q debe ser un número real finito y no negativo (recibido: $q)"))
    return (-w * s, -w * c)
end
