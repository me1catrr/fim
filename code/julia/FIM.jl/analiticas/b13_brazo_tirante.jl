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

module AnaliticaB13

"""
    solucion(; L, h, E, A, I, Et, At, P) -> NamedTuple

Solución cerrada de B-13 en unidades SI. Signos: desplazamientos y giros
según X₂D, Y₂D y giro antihorario; esfuerzos según ADR-010; reacciones como
fuerzas y momentos de los apoyos sobre la estructura (antihorario > 0).
Con `Et * At == 0` reproduce el voladizo sin tirante (X = 0).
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

    F = P - X * sa                    # carga vertical neta hacia abajo sobre el voladizo
    H = X * ca                        # compresión que el tirante transmite al brazo
    delta = F * fb                    # flecha de B (hacia abajo, > 0)

    # Energía de deformación (Menabrea) y trabajo de la carga (Clapeyron).
    U = F^2 * L^3 / (6 * E * I) + H^2 * L / (2 * E * A) +
        (ft == Inf ? 0.0 : X^2 * Lt / (2 * Et * At))

    return (
        Lt = Lt, sen_alfa = sa, cos_alfa = ca,
        f11 = f11, d1P = d1P, X = X,
        # Desplazamientos de B (sistema 2D)
        delta = delta,
        u_B = -H * fa,                        # acortamiento del brazo
        v_B = -delta,
        phi_B = -F * L^2 / (2 * E * I),       # giro horario de la punta
        # Esfuerzos (ADR-010)
        N_brazo = -H,                         # compresión
        V_brazo = -F,                         # constante
        M_A = -F * L,                         # flector en el empotramiento (tracciona la fibra superior)
        M_B = 0.0,                            # extremo articulado al tirante, sin momento aplicado
        N_tirante = X,
        # Reacciones (apoyos sobre la estructura)
        R_A = (X = H, Y = F, M = F * L),      # M antihorario
        R_C = (X = -X * ca, Y = X * sa),
        # Energía
        U = U,
        trabajo = P * delta / 2,
        # Casos límite (derivación §4)
        delta_sin_tirante = P * fb,
        k_brazo = 1 / fb,
        k_tirante = ft == Inf ? 0.0 : sa^2 / ft,
        delta_brazo_axil_rigido = P / (1 / fb + (ft == Inf ? 0.0 : sa^2 / ft)),
    )
end

end # module AnaliticaB13
