# Soluciones ANALÍTICAS de los benchmarks básicos B-03, B-04, B-06 y B-08
# (planificacion/benchmarks.md).
#
# Independientes del motor: este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.
#
# Unidades SI. Signos: desplazamientos y giros según X₂D, Y₂D y giro
# antihorario (ADR-012); esfuerzos según ADR-010 (N > 0 a tracción; M > 0 si
# tracciona la fibra inferior); reacciones como fuerzas de los apoyos sobre
# la estructura.

module AnaliticaBasicos

"""
    b03(; k1, k2, F) -> NamedTuple

B-03 · Dos muelles en serie: nudo 1 fijo, muelle k1 entre 1 y 2, muelle k2
entre 2 y 3, fuerza F en el nudo 3 (sentido +X). Los dos muelles transmiten
F (serie): u₂ = F/k1, u₃ = F(1/k1 + 1/k2), reacción en 1 igual a −F.
"""
function b03(; k1, k2, F)
    return (u2 = F / k1, u3 = F * (1 / k1 + 1 / k2), N1 = F, N2 = F, R1 = -F,
            k_equivalente = 1 / (1 / k1 + 1 / k2),
            U = F^2 * (1 / k1 + 1 / k2) / 2)
end

"""
    b04(; L, E, A, P) -> NamedTuple

B-04 · Barra horizontal empotrada–libre de longitud L con carga axial P en
el extremo libre (P > 0 la alarga). δ = PL/(EA); N = P (tracción);
reacción horizontal −P. (Las barras inclinadas se verifican en B-06.)
"""
function b04(; L, E, A, P)
    δ = P * L / (E * A)
    return (delta = δ, N = P, R = (X = -P,), U = P * δ / 2)
end

"""
    b06(; L, E, A, P, theta, I_seccion = nothing) -> NamedTuple

B-06 · Celosía simétrica de dos barras iguales (longitud L) que forman un
ángulo `theta` (rad) con la horizontal y se unen en un vértice superior;
carga vertical P hacia abajo en el vértice. Equilibrio del vértice:
2N sen θ = −P ⇒ N = −P/(2 sen θ) (compresión). Compatibilidad: el vértice
baja δ = PL/(2EA sen²θ) (el acortamiento de cada barra es δ sen θ).
Reacciones (apoyos sobre la estructura): vertical P/2 hacia arriba en cada
apoyo y horizontal hacia el centro, +P cos θ/(2 sen θ) en el izquierdo y
−P cos θ/(2 sen θ) en el derecho (la barra comprimida empuja cada apoyo
hacia fuera).

Hipótesis «sin pandeo»: si se da la inercia `I_seccion` [m⁴], se devuelve la
carga crítica de Euler de cada barra biarticulada, P_cr = π²EI/L², y la
relación |N|/P_cr.
"""
function b06(; L, E, A, P, theta, I_seccion = nothing)
    s, c = sin(theta), cos(theta)
    N = -P / (2s)
    δ = P * L / (2 * E * A * s^2)
    base = (N = N, delta = δ, v_vertice = -δ, u_vertice = 0.0,
            R_izq = (X = -N * c, Y = P / 2), R_der = (X = N * c, Y = P / 2),
            U = P * δ / 2)
    I_seccion === nothing && return base
    Pcr = π^2 * E * I_seccion / L^2
    return merge(base, (pandeo = (P_cr = Pcr, relacion = abs(N) / Pcr),))
end

"""
    b08(; L, E, I, P, x = [L]) -> NamedTuple

B-08 · Voladizo de Euler–Bernoulli empotrado en x = 0, con carga P hacia
abajo en x = L. Flecha v(x) = −P x²(3L − x)/(6EI) (hacia abajo < 0) y giro
φ(x) = −P x(2L − x)/(2EI); en el extremo, δ = PL³/(3EI) y θ = PL²/(2EI)
(horario). Esfuerzos (ADR-010): V = −P constante, M(x) = −P(L − x), M en el
empotramiento −PL (tracciona la fibra superior). Reacciones: vertical P
hacia arriba y momento PL antihorario.
"""
function b08(; L, E, I, P, x = [L])
    v(ξ) = -P * ξ^2 * (3L - ξ) / (6 * E * I)
    φ(ξ) = -P * ξ * (2L - ξ) / (2 * E * I)
    return (delta = P * L^3 / (3 * E * I), theta = P * L^2 / (2 * E * I),
            v = v.(x), phi = φ.(x),
            V = -P, M = -P .* (L .- x), M_empotramiento = -P * L,
            R = (Y = P, M = P * L), U = P^2 * L^3 / (6 * E * I))
end

end # module AnaliticaBasicos
