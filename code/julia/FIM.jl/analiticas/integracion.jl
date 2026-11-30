# Soluciones ANALÍTICAS de N4 (contrato-n4.md §4): G-1, G-3 (carga
# triangular), B-17, B-26 y B-27.
#
# Independientes del motor: este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.

module AnaliticaIntegracion

"""∫₋₁¹ ξᵏ dξ = 2/(k + 1) si k es par y 0 si es impar (G-1)."""
monomio(k) = iseven(k) ? 2 / (k + 1) : 0.0

"""
Error de la cuadratura de Gauss–Legendre de n puntos para ξ^(2n), con el
convenio exacta − cuadratura (positivo): por la fórmula del resto,
E_n = 2^(2n+1) (n!)⁴ / ((2n + 1) ((2n)!)³) · f^(2n), con f^(2n) = (2n)!:

    E_n = 2^(2n+1) (n!)⁴ / ((2n + 1) ((2n)!)²)   (2/3, 8/45, … para n = 1, 2).
"""
error_gauss_monomio(n) = 2.0^(2n + 1) * factorial(n)^4 / ((2n + 1) * Float64(factorial(2n))^2)

"""
Cargas nodales equivalentes locales de una viga con carga triangular
q(x̄) = q₀ x̄/L según +ȳ (G-3), en (v̄_i, φ_i, v̄_j, φ_j), por integración
exacta de Hermite × carga: q₀L·(3/20, L/30, 7/20, −L/20).
"""
triangular_hermite(q0, L) = q0 * L .* [3 / 20, L / 30, 7 / 20, -L / 20]

"""
Error conocido de la carga triangular con 2 puntos de Gauss (G-3, H5 de la
revisión): f₂ − f = q₀L·(−1/90, −L/180, 1/90, −L/180). El integrando
(Hermite cúbica × carga lineal) es de grado 4 y la regla de 2 puntos solo
integra exactamente hasta grado 3; el error es el resto de Gauss aplicado al
término de grado 4 de cada H_i·s (coeficientes 2, 1, −2, 1 en s⁴, por L).
"""
triangular_hermite_error_2puntos(q0, L) = q0 * L .* [-1 / 90, -L / 180, 1 / 90, -L / 180]

"""
    b17(; L, E, A, q0, x) -> (u, U, N)

Barra empotrada en x = 0 y libre en x = L, EA constante, carga axial
q(x) = q₀x/L: N(x) = q₀(L² − x²)/(2L), u(x) = q₀(L²x/2 − x³/6)/(EA·L),
U = ½∫N²/(EA) dx = q₀²L³/(15EA).
"""
b17(; L, E, A, q0, x, kw...) = (u = [q0 * (L^2 * ξ / 2 - ξ^3 / 6) / (E * A * L) for ξ in x],
                         U = q0^2 * L^3 / (15 * E * A),
                         N = [q0 * (L^2 - ξ^2) / (2L) for ξ in x])

"""
    b26(; L, E, A0, c, P) -> (u_L, U)

Barra de sección A(x) = A₀(1 − c x/L), 0 < c < 1, empotrada en x = 0, con
carga P de tracción en x = L: u(L) = ∫₀ᴸ P/(E A(x)) dx = −(PL/(E A₀ c))·ln(1 − c)
(con log1p), U = ½ P u(L).
"""
function b26(; L, E, A0, c, P, kw...)
    uL = -P * L / (E * A0 * c) * log1p(-c)
    return (u_L = uL, U = P * uL / 2)
end

"""
    b27(; L, E, I0, c, P) -> (delta, U)

Voladizo empotrado en x = 0 con I(x) = I₀(1 − c x/L)³ y carga P (según −ȳ)
en x = L. Por el PTV, con M = −P(L − x):

    δ = ∫₀ᴸ P (L − x)²/(E I(x)) dx = (PL³/(E I₀))·[−ln(1 − c)/c − 1 − c/2]/c²,

con log1p (contrato N4 §5); para c pequeño, el corchete entre c² tiende a
1/3 + c/4 + c²/5 + … (voladizo prismático, PL³/(3EI₀)). U = ½ P δ.
"""
function b27(; L, E, I0, c, P, kw...)
    δ = P * L^3 / (E * I0) * (-log1p(-c) / c - 1 - c / 2) / c^2
    return (delta = δ, U = P * δ / 2)
end

end # module AnaliticaIntegracion
