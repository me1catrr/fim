# Integración numérica, funciones de forma y matrices elementales integradas
# (N4; planificacion/contrato-n4.md §3).
#
# Convenio del contrato (§2): las funciones de forma reciben la coordenada
# local x̄ ∈ [0, L] y la longitud L; la coordenada natural ξ ∈ [−1, 1]
# (x̄ = L(1 + ξ)/2, jacobiano L/2) solo aparece dentro de
# `puntos_gauss_legendre` e `integrar_gauss`. Grados de libertad locales: los
# de N2 (barra: ū_i, v̄_i, ū_j, v̄_j; viga: ū_i, v̄_i, φ_i, ū_j, v̄_j, φ_j).

"""
    puntos_gauss_legendre(n) -> (ξ, w)

Nodos ξ (ordenados de menor a mayor) y pesos w de la cuadratura de
Gauss–Legendre de `n` puntos en [−1, 1], para n = 1 … 5, todos en **forma
cerrada** (raíces del polinomio de Legendre P_n y w_i = 2/((1 − ξ_i²) P_n′(ξ_i)²)):

- n = 1: ξ = 0, w = 2;
- n = 2: ξ = ±1/√3, w = 1;
- n = 3: ξ = 0, ±√(3/5); w = 8/9, 5/9;
- n = 4: ξ = ±√(3/7 ∓ (2/7)√(6/5)); w = (18 ± √30)/36;
- n = 5: ξ = 0, ±(1/3)√(5 ∓ 2√(10/7)); w = 128/225, (322 ± 13√70)/900.

Es exacta para polinomios de grado ≤ 2n − 1 (lo comprueba G-1 sin ninguna
fuente tabulada). Lanza `ArgumentError` si n está fuera de 1 … 5: el curso
no necesita más (contrato N4 §7).
"""
function puntos_gauss_legendre(n::Integer)
    if n == 1
        return ([0.0], [2.0])
    elseif n == 2
        a = 1 / sqrt(3)
        return ([-a, a], [1.0, 1.0])
    elseif n == 3
        a = sqrt(3 / 5)
        return ([-a, 0.0, a], [5 / 9, 8 / 9, 5 / 9])
    elseif n == 4
        a = sqrt(3 / 7 - 2 / 7 * sqrt(6 / 5)); b = sqrt(3 / 7 + 2 / 7 * sqrt(6 / 5))
        wa = (18 + sqrt(30)) / 36; wb = (18 - sqrt(30)) / 36
        return ([-b, -a, a, b], [wb, wa, wa, wb])
    elseif n == 5
        a = sqrt(5 - 2sqrt(10 / 7)) / 3; b = sqrt(5 + 2sqrt(10 / 7)) / 3
        wa = (322 + 13sqrt(70)) / 900; wb = (322 - 13sqrt(70)) / 900
        return ([-b, -a, 0.0, a, b], [wb, wa, 128 / 225, wa, wb])
    end
    throw(ArgumentError("n = $n puntos de Gauss: solo se dispone de n = 1 … 5 (exactos hasta grado 9), suficientes para el curso"))
end

"""
    integrar_gauss(g, a, b; n) -> ∫ₐᵇ g(x) dx

Cuadratura de Gauss–Legendre de `n` puntos en [a, b] con el cambio
x = (a + b)/2 + (b − a)/2·ξ (jacobiano (b − a)/2). `g` puede devolver un
escalar o una matriz (entonces se integra componente a componente). Es el
único integrador de FIM.jl: lo usan las rigideces integradas y las cargas
nodales equivalentes con cargas que son función.
"""
function integrar_gauss(g, a, b; n::Integer)
    (isfinite(a) && isfinite(b)) || throw(ArgumentError("los límites deben ser finitos"))
    ξ, w = puntos_gauss_legendre(n)
    c, j = (a + b) / 2, (b - a) / 2
    s = w[1] * g(c + j * ξ[1])
    for k in 2:length(ξ)
        s = s + w[k] * g(c + j * ξ[k])
    end
    return j * s
end

# Coordenada local comprobada: x̄ ∈ [0, L] salvo un margen de redondeo
# relativo de 8·eps (pasar la coordenada global en lugar de la local es un
# error frecuente y extrapolaría sin avisar; H6 de la revisión de N4).
function _abscisa(x, L)
    L = _positivo("L", L)
    isfinite(x) || throw(ArgumentError("x̄ debe ser finita"))
    -8eps() * L <= x <= L * (1 + 8eps()) ||
        throw(ArgumentError("x̄ = $x fuera del elemento [0, L] con L = $L: las funciones de forma reciben la coordenada LOCAL (use x -> f(x0 + x) para una función de la coordenada global)"))
    return Float64(x), L
end

"""
    funciones_forma_barra(x, L) -> N (1×2)

Funciones de forma lineales de la barra en la coordenada local x̄ ∈ [0, L]:
N₁ = 1 − x̄/L, N₂ = x̄/L (interpolan ū_i, ū_j).
"""
function funciones_forma_barra(x, L)
    x, L = _abscisa(x, L)
    return [1 - x / L x / L]
end

"""
    derivadas_forma_barra(x, L) -> B (1×2)

B = dN/dx̄ = [−1, 1]/L [1/m] (constante: deformación axil uniforme).
"""
function derivadas_forma_barra(x, L)
    _, L = _abscisa(x, L)
    return [-1 / L 1 / L]
end

"""
    funciones_forma_hermite(x, L) -> H (1×4)

Funciones de forma de Hermite (viga de Euler–Bernoulli) en x̄ ∈ [0, L], con
s = x̄/L, para (v̄_i, φ_i, v̄_j, φ_j):

    H₁ = 1 − 3s² + 2s³,  H₂ = L(s − 2s² + s³),  H₃ = 3s² − 2s³,  H₄ = L(−s² + s³).
"""
function funciones_forma_hermite(x, L)
    x, L = _abscisa(x, L)
    s = x / L
    return [1 - 3s^2 + 2s^3 L * (s - 2s^2 + s^3) 3s^2 - 2s^3 L * (-s^2 + s^3)]
end

"""
    curvatura_forma_hermite(x, L) -> B (1×4)

B = d²H/dx̄² [1/m², 1/m, 1/m², 1/m]: la curvatura es v̄″ = B·(v̄_i, φ_i, v̄_j, φ_j):

    B = [(−6 + 12s)/L², (−4 + 6s)/L, (6 − 12s)/L², (−2 + 6s)/L].
"""
function curvatura_forma_hermite(x, L)
    x, L = _abscisa(x, L)
    s = x / L
    return [(-6 + 12s) / L^2 (-4 + 6s) / L (6 - 12s) / L^2 (-2 + 6s) / L]
end

# Propiedad de sección: número positivo o función de x̄ (se comprueba que es
# positiva y finita en cada punto de integración).
function _propiedad(nombre, p)
    if p isa Real
        v = _positivo(nombre, p)
        return x -> v
    end
    applicable(p, 0.0) || throw(ArgumentError("$nombre debe ser un número positivo o una función de x̄"))
    return function (x)
        v = p(x)
        (v isa Real && isfinite(v) && v > 0) ||
            throw(ArgumentError("$nombre(x̄ = $x) = $v: debe ser real, finito y positivo"))
        return Float64(v)
    end
end

"""
    rigidez_local_barra2d_integrada(E, A, L; n_gauss = 2) -> K̄ (4×4)

Rigidez local de la barra articulada obtenida integrando
K̄_axil = ∫₀ᴸ Bᵀ E A(x̄) B dx̄ con `integrar_gauss` y expandida a los gdl
locales de N2 (ū_i, v̄_i, ū_j, v̄_j), como [`rigidez_local_barra2d`](@ref).
`A` es un número [m²] o una función A(x̄) (por ejemplo, la sección lineal
`x -> A₀*(1 - c*x/L)`); con B constante, la cuadratura es exacta si A es un
polinomio de grado ≤ 2·n_gauss − 1. Se pasa a globales con
`transformacion_barra2d`: Tᵀ K̄ T.
"""
function rigidez_local_barra2d_integrada(E, A, L; n_gauss::Integer = 2)
    E = _positivo("E", E); L = _positivo("L", L)
    Af = _propiedad("A", A)
    Ka = integrar_gauss(x -> transpose(derivadas_forma_barra(x, L)) * (E * Af(x)) * derivadas_forma_barra(x, L),
                        0.0, L; n = n_gauss)
    K = zeros(4, 4)
    K[[1, 3], [1, 3]] = Ka
    return _simetrizar(K)
end

"""
    rigidez_local_viga2d_integrada(E, A, I, L; n_gauss = 3) -> K̄ (6×6)

Rigidez local del elemento viga-pórtico (Euler–Bernoulli con axil)
obtenida por integración: parte axil ∫ Bᵀ E A B dx̄ (funciones lineales) en
(ū_i, ū_j) y de flexión ∫ Bᵀ E I(x̄) B dx̄ (curvaturas de Hermite) en
(v̄_i, φ_i, v̄_j, φ_j), con el orden de gdl de [`rigidez_local_viga2d`](@ref).
`A` e `I` son números o funciones de x̄. La flexión es exacta si I es un
polinomio de grado ≤ 2·n_gauss − 3 (B lineal): con I cúbica (canto lineal
en una sección rectangular), 3 puntos. Con 1 punto la parte de flexión
tiene rango 1 en lugar de 2 (modo espurio φ_i = φ_j; B-27).
"""
function rigidez_local_viga2d_integrada(E, A, I, L; n_gauss::Integer = 3)
    E = _positivo("E", E); L = _positivo("L", L)
    Af = _propiedad("A", A); If = _propiedad("I", I)
    Ka = integrar_gauss(x -> transpose(derivadas_forma_barra(x, L)) * (E * Af(x)) * derivadas_forma_barra(x, L),
                        0.0, L; n = n_gauss)
    Kf = integrar_gauss(x -> transpose(curvatura_forma_hermite(x, L)) * (E * If(x)) * curvatura_forma_hermite(x, L),
                        0.0, L; n = n_gauss)
    K = zeros(6, 6)
    K[[1, 4], [1, 4]] = Ka
    K[[2, 3, 5, 6], [2, 3, 5, 6]] = Kf
    return _simetrizar(K)
end

"""
    energia_deformacion(K, u) -> ½ uᵀ K u [J]

Energía de deformación de un estado de desplazamientos `u` con la rigidez
`K` (de un elemento o de la estructura). El error de energía frente a una
referencia, U_ref − U_h, es una resta y no necesita función propia.
"""
function energia_deformacion(K, u)
    size(K, 1) == size(K, 2) == length(u) || throw(DimensionMismatch("K debe ser cuadrada y del tamaño de u"))
    return dot(u, K * u) / 2
end
