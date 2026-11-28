# B-13 · Brazo en voladizo reforzado con un tirante: solución ANALÍTICA.
#
# Independiente del motor (planificacion/benchmarks.md, «Reglas de
# implementación»): este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.
#
# Derivación: planificacion/derivaciones/b13-brazo-tirante.md (método de
# flexibilidad con el esfuerzo del tirante X como incógnita hiperestática).
#
# Geometría (sistema computacional 2D, ADR-012): A = (0, 0) empotramiento,
# B = (L, 0) extremo del brazo, C = (0, h) anclaje del tirante. Carga P
# vertical hacia abajo en B. Hipótesis: pequeños desplazamientos, elástico
# lineal, Euler–Bernoulli con deformación axil del brazo, tirante solo a
# axil, sin pandeo.
#
# Signos: desplazamientos y giros según X₂D, Y₂D y giro antihorario;
# esfuerzos según ADR-010; reacciones como fuerzas y momentos de los apoyos
# sobre la estructura (antihorario > 0).

module AnaliticaB13

"""
    estatica(X; L, h, E, A, I, Et, At, P) -> NamedTuple

Estructura base (voladizo AB) cargada con P y con la fuerza de un tirante de
esfuerzo `X` (tracción > 0): esfuerzos, reacciones, desplazamientos de B y
energía de deformación U(X), **para un X cualquiera**. Solo usa estática y
la teoría del voladizo; no impone la compatibilidad del tirante.

Sirve para dos cosas:
- con el X de la compatibilidad, da la solución analítica ([`solucion`](@ref));
- con el X que calcula el motor, permite comprobar el resto de la solución
  matricial de forma independiente (reacciones, flecha, acortamiento,
  energía de Menabrea).
"""
function estatica(X; L, h, E, A, I, Et, At, P)
    Lt = sqrt(L^2 + h^2)
    sa = h / Lt
    ca = L / Lt
    F = P - X * sa                    # carga vertical neta hacia abajo sobre el voladizo
    H = X * ca                        # compresión que el tirante transmite al brazo
    Ut = Et * At == 0 ? 0.0 : X^2 * Lt / (2 * Et * At)
    return (
        delta = F * L^3 / (3 * E * I),        # flecha de B (hacia abajo, > 0)
        u_B = -H * L / (E * A),               # acortamiento del brazo
        phi_B = -F * L^2 / (2 * E * I),       # giro horario de la punta
        N_brazo = -H,
        V_brazo = -F,
        M_A = -F * L,                         # flector en el empotramiento
        R_A = (X = H, Y = F, M = F * L),      # momento de reacción antihorario
        R_C = (X = -X * ca, Y = X * sa),
        U = F^2 * L^3 / (6 * E * I) + H^2 * L / (2 * E * A) + Ut,   # Menabrea
    )
end

"""
    solucion(; L, h, E, A, I, Et, At, P) -> NamedTuple

Solución cerrada de B-13 en unidades SI: X por compatibilidad
(f₁₁ X + δ₁P = 0) y el resto con [`estatica`](@ref). Con `Et * At == 0`
reproduce el voladizo sin tirante (X = 0).
"""
function solucion(; L, h, E, A, I, Et, At, P)
    Lt = sqrt(L^2 + h^2)              # longitud del tirante
    sa = h / Lt                       # sen α (α: ángulo brazo–tirante en B)
    ca = L / Lt                       # cos α
    fb = L^3 / (3 * E * I)            # flexibilidad a flexión del voladizo [m/N]
    fa = L / (E * A)                  # flexibilidad axil del brazo [m/N]
    ft = Et * At == 0 ? Inf : Lt / (Et * At)   # flexibilidad del tirante [m/N]

    f11 = sa^2 * fb + ca^2 * fa + ft          # coeficiente de flexibilidad
    d1P = -P * sa * fb                        # término de carga
    X = ft == Inf ? 0.0 : -d1P / f11          # esfuerzo del tirante (tracción > 0)

    e = estatica(X; L, h, E, A, I, Et, At, P)
    return (
        Lt = Lt, sen_alfa = sa, cos_alfa = ca,
        f11 = f11, d1P = d1P, X = X,
        delta = e.delta, u_B = e.u_B, v_B = -e.delta, phi_B = e.phi_B,
        N_brazo = e.N_brazo, V_brazo = e.V_brazo, M_A = e.M_A, M_B = 0.0,
        N_tirante = X,
        R_A = e.R_A, R_C = e.R_C,
        U = e.U,
        trabajo = P * e.delta / 2,            # Clapeyron: debe ser igual a U
        # Casos límite (derivación §4)
        delta_sin_tirante = P * fb,
        k_brazo = 1 / fb,
        k_tirante = ft == Inf ? 0.0 : sa^2 / ft,
        delta_brazo_axil_rigido = P / (1 / fb + (ft == Inf ? 0.0 : sa^2 / ft)),
    )
end

"""
    solucion_celosia(; L, h, E, A, I, Et, At, P) -> NamedTuple

Variante con A articulado y muelle de giro k_φ = 0, con tirante. Es una
celosía de dos barras: el brazo, articulado en A y en B y sin cargas en el
vano, es una biela (V = M = 0). Equilibrio del nudo B:
X = P/sen α, N_brazo = −P cos α/sen α. Desplazamientos de B por
compatibilidad de las dos barras:

- brazo (dirección X₂D): u_B = N_brazo·L/(EA);
- tirante (e = (cos α, −sen α)): u_B cos α − v_B sen α = X L_t/(E_tA_t).

El brazo gira como sólido rígido: φ_A = φ_B = v_B/L.
"""
function solucion_celosia(; L, h, E, A, I, Et, At, P)
    Lt = sqrt(L^2 + h^2)
    sa = h / Lt
    ca = L / Lt
    X = P / sa
    N = -P * ca / sa
    u_B = N * L / (E * A)
    alargamiento = X * Lt / (Et * At)
    v_B = (u_B * ca - alargamiento) / sa
    return (X = X, N_brazo = N, V_brazo = 0.0, M_A = 0.0,
            u_B = u_B, v_B = v_B, phi = v_B / L,
            R_A = (X = -N, Y = 0.0), R_C = (X = -X * ca, Y = X * sa),
            U = N^2 * L / (2 * E * A) + X^2 * Lt / (2 * Et * At),
            trabajo = -P * v_B / 2)
end

end # module AnaliticaB13
