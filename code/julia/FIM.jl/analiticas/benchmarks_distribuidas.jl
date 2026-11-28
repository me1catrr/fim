# Soluciones ANALÍTICAS de los benchmarks con cargas distribuidas B-05,
# B-09, B-10, B-11 y B-12 (planificacion/benchmarks.md).
#
# Independientes del motor: este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.
#
# Unidades SI. Vigas horizontales con carga uniforme w > 0 hacia ABAJO
# (qȳ = −w en ejes locales). Signos: desplazamientos y giros según X₂D, Y₂D
# y giro antihorario (ADR-012); esfuerzos según ADR-010 (N > 0 a tracción;
# M > 0 si tracciona la fibra inferior; V > 0 según +ȳ en la cara de normal
# +x̄, dM/dx̄ = −V); reacciones como fuerzas y momentos de los apoyos sobre
# la estructura (momento antihorario > 0).
# Hipótesis: pequeños desplazamientos, elástico lineal, Euler–Bernoulli,
# sección constante.

module AnaliticaDistribuidas

"""
    b05(; L, E, A, q, x) -> NamedTuple

B-05 · Barra empotrada en x = 0 y libre en x = L con carga axial uniforme
q [N/m] según +x (tracción). u(x) = q(Lx − x²/2)/(EA), u(L) = qL²/(2EA);
N(x) = q(L − x); reacción −qL.
"""
function b05(; L, E, A, q, x)
    return (u = [q * (L * ξ - ξ^2 / 2) / (E * A) for ξ in x], u_L = q * L^2 / (2 * E * A),
            N = [q * (L - ξ) for ξ in x], R = -q * L, U = q^2 * L^3 / (6 * E * A))
end

"""
    b09(; L, E, I, w, x) -> NamedTuple

B-09 · Voladizo empotrado en x = 0 con carga uniforme w hacia abajo.
v(x) = −w x²(6L² − 4Lx + x²)/(24EI), φ(x) = −w x(3L² − 3Lx + x²)/(6EI);
en el extremo δ = wL⁴/(8EI) y θ = wL³/(6EI) (horario). M(x) = −w(L − x)²/2,
V(x) = −w(L − x). Reacciones: vertical wL y momento wL²/2 antihorario.
"""
function b09(; L, E, I, w, x)
    return (v = [-w * ξ^2 * (6L^2 - 4L * ξ + ξ^2) / (24 * E * I) for ξ in x],
            phi = [-w * ξ * (3L^2 - 3L * ξ + ξ^2) / (6 * E * I) for ξ in x],
            delta = w * L^4 / (8 * E * I), theta = w * L^3 / (6 * E * I),
            M = [-w * (L - ξ)^2 / 2 for ξ in x], V = [-w * (L - ξ) for ξ in x],
            R = (Y = w * L, M = w * L^2 / 2), U = w^2 * L^5 / (40 * E * I))
end

"""
    b10(; L, E, I, w, x) -> NamedTuple

B-10 · Viga biapoyada (articulación en x = 0, apoyo deslizante en x = L) con
carga uniforme w hacia abajo. v(x) = −w x(L³ − 2Lx² + x³)/(24EI),
φ(x) = −w(L³ − 6Lx² + 4x³)/(24EI); δ_máx = 5wL⁴/(384EI) en L/2;
M(x) = w x(L − x)/2, M_máx = wL²/8; V(x) = w(x − L/2); reacciones wL/2.
"""
function b10(; L, E, I, w, x)
    return (v = [-w * ξ * (L^3 - 2L * ξ^2 + ξ^3) / (24 * E * I) for ξ in x],
            phi = [-w * (L^3 - 6L * ξ^2 + 4ξ^3) / (24 * E * I) for ξ in x],
            delta_max = 5 * w * L^4 / (384 * E * I), M_max = w * L^2 / 8,
            M = [w * ξ * (L - ξ) / 2 for ξ in x], V = [w * (ξ - L / 2) for ξ in x],
            R = (A = w * L / 2, B = w * L / 2), U = w^2 * L^5 / (240 * E * I))
end

"""
    b11(; L, E, I, w, x) -> NamedTuple

B-11 · Viga empotrada en x = 0 y apoyada en x = L con carga uniforme w hacia
abajo (hiperestática de grado 1). Reacciones R_B = 3wL/8, R_A = 5wL/8 y
momento de empotramiento wL²/8 antihorario; M(0) = −wL²/8 (tracciona la
fibra superior). v(x) = −w x²(3L² − 5Lx + 2x²)/(48EI),
φ(x) = −w x(6L² − 15Lx + 8x²)/(48EI); M(x) = −wL²/8 + 5wLx/8 − wx²/2;
V(x) = −5wL/8 + wx.
"""
function b11(; L, E, I, w, x)
    return (v = [-w * ξ^2 * (3L^2 - 5L * ξ + 2ξ^2) / (48 * E * I) for ξ in x],
            phi = [-w * ξ * (6L^2 - 15L * ξ + 8ξ^2) / (48 * E * I) for ξ in x],
            M = [-w * L^2 / 8 + 5w * L * ξ / 8 - w * ξ^2 / 2 for ξ in x],
            V = [-5w * L / 8 + w * ξ for ξ in x],
            R = (A = 5w * L / 8, B = 3w * L / 8, M_A = w * L^2 / 8),
            M_empotramiento = -w * L^2 / 8, U = w^2 * L^5 / (640 * E * I))
end

"""
    b12(; L, E, I, w, x) -> NamedTuple

B-12 · Viga continua de dos vanos iguales L (apoyos en 0, L y 2L) con carga
uniforme w hacia abajo (hiperestática de grado 1). Por simetría, cada vano se
comporta como una viga apoyada–empotrada con el empotramiento en el apoyo
central. Reacciones 3wL/8, 5wL/4 y 3wL/8; M en el apoyo central −wL²/8.
En el primer vano (0 ≤ x ≤ L): v(x) = −w x(L³ − 3Lx² + 2x³)/(48EI),
M(x) = 3wLx/8 − wx²/2, V(x) = −3wL/8 + wx; el segundo vano es simétrico.
`x` puede recorrer los dos vanos (0 ≤ x ≤ 2L). V salta en el apoyo central:
`tramo` (1 o 2 por punto) indica a qué vano pertenece cada x; por defecto,
x ≤ L es el primero.
"""
function b12(; L, E, I, w, x, tramo = nothing)
    tr = tramo === nothing ? [ξ <= L ? 1 : 2 for ξ in x] : tramo
    v = Float64[]; phi = Float64[]; M = Float64[]; V = Float64[]
    for (ξ, k) in zip(x, tr)
        s, sg = k == 1 ? (ξ, 1.0) : (2L - ξ, -1.0)      # coordenada simétrica y signo del giro
        push!(v, -w * s * (L^3 - 3L * s^2 + 2s^3) / (48 * E * I))
        push!(phi, sg * (-w * (L^3 - 9L * s^2 + 8s^3) / (48 * E * I)))
        push!(M, 3w * L * s / 8 - w * s^2 / 2)
        push!(V, sg * (-3w * L / 8 + w * s))
    end
    return (v = v, phi = phi, M = M, V = V,
            R = (A = 3w * L / 8, B = 5w * L / 4, C = 3w * L / 8),
            M_apoyo_central = -w * L^2 / 8, U = w^2 * L^5 / (320 * E * I))
end

end # module AnaliticaDistribuidas
