# Soluciones ANALÍTICAS de B-14 (pórtico), B-21 (sistemas de ADR-012) y
# B-22/B-23 (brazo inclinado en el plano y–z), planificacion/benchmarks.md.
#
# Independientes del motor: este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.
#
# Signos: momentos de extremo de barra antihorarios positivos (pendiente-
# deflexión); esfuerzos según ADR-010; reacciones como acciones de los
# apoyos sobre la estructura (momento antihorario > 0); sistema
# computacional 2D de ADR-012.

module AnaliticaPorticos

# ---------------------------------------------------------------------------
# B-14 · Pórtico de un vano con pilares biempotrados (pendiente-deflexión)
# ---------------------------------------------------------------------------

"""
    b14(; h, b, E, Ic, Ib, H) -> NamedTuple

Pórtico de un vano: pilares de altura h e inercia Ic empotrados en la base,
dintel de luz b e inercia Ib unido rígidamente; carga horizontal H repartida
en H/2 en cada nudo superior (+X). Hipótesis: pilares y dintel axialmente
rígidos (sin acortamientos), Euler–Bernoulli.

Por antisimetría, los dos nudos superiores giran lo mismo (θ) y se desplazan
lo mismo (Δ). Con k = (Ib/b)/(Ic/h), la pendiente-deflexión da

- θ = −(6Δ/h)/(4 + 6k) (giro horario);
- rigidez lateral K = H/Δ = (24EIc/h³)(1 + 6k)/(4 + 6k), que tiende a
  24EIc/h³ cuando el dintel es infinitamente rígido (k → ∞) y a 6EIc/h³
  cuando no tiene rigidez (dos voladizos).

Los pilares no se acortan (u_Y de cabeza impedido), así que su axil en el
modelo es nulo; el axil físico de los pilares, ∓12EIbθ/b² (∓4500 N con los
datos de B-14), lo transmiten esos apoyos de cabeza (R_cabeza_Y).

Momentos de extremo (antihorarios sobre la barra): pilar en la base
M_b = (2EIc/h)(θ + 3Δ/h), en cabeza M_c = (2EIc/h)(2θ + 3Δ/h); dintel
M_d = 6EIbθ/b en los dos extremos. Esfuerzos (ADR-010, pilares con x̄ hacia
arriba, dintel de izquierda a derecha): M_pilar(0) = −M_b,
M_pilar(h) = M_c, M_dintel(0) = −M_d, M_dintel(b) = M_d. Reacciones
verticales en cabeza (pilares sin axil): ±12EIbθ/b², por el equilibrio del
dintel.
"""
function b14(; h, b, E, Ic, Ib, H)
    k = (Ib / b) / (Ic / h)
    K = 24 * E * Ic / h^3 * (1 + 6k) / (4 + 6k)
    Δ = H / K
    θ = -(6Δ / h) / (4 + 6k)
    Mb = 2 * E * Ic / h * (θ + 3Δ / h)
    Mc = 2 * E * Ic / h * (2θ + 3Δ / h)
    Md = 6 * E * Ib * θ / b
    return (k = k, K = K, K_limite = 24 * E * Ic / h^3, relacion_limite = (1 + 6k) / (4 + 6k),
            Delta = Δ, theta = θ,
            M_pilar = (base = -Mb, cabeza = Mc), M_dintel = (i = -Md, j = Md),
            V_pilar = -(Mc + Mb) / h,
            R_base = (X = -H / 2, M = Mb),                   # cada base
            # Equilibrio del dintel: fuerzas verticales en sus extremos
            # F_i = (M_d,i + M_d,j)/b = 12EIbθ/b² y F_j = −F_i; con los pilares
            # sin axil, las dan los apoyos de cabeza. Con H hacia +X el vuelco es
            # horario: la cabeza izquierda tira hacia abajo (θ < 0 ⇒ F_i < 0).
            R_cabeza_Y = (izquierda = 12 * E * Ib * θ / b^2, derecha = -12 * E * Ib * θ / b^2),
            U = H * Δ / 2)
end

# ---------------------------------------------------------------------------
# B-21 · Sistemas de referencia (álgebra vectorial explícita)
# ---------------------------------------------------------------------------

producto_vectorial(a, b) = [a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]]
escalar(a, b) = a[1] * b[1] + a[2] * b[2] + a[3] * b[3]

"""
    base_2d() -> (e_x, e_X, e_Y)

Vectores, en componentes del sistema global físico (x, y, z), del eje de
seguimiento e_x y de los ejes del sistema computacional 2D: e_X = −e_z,
e_Y = e_y (ADR-012).
"""
base_2d() = ([1.0, 0.0, 0.0], [0.0, 0.0, -1.0], [0.0, 1.0, 0.0])

"""
    proyectar_2d(p) -> (X, Y)

Coordenadas 2D de un vector físico p = (p_x, p_y, p_z) del plano y–z:
X = p·e_X, Y = p·e_Y.
"""
function proyectar_2d(p)
    _, eX, eY = base_2d()
    return (escalar(p, eX), escalar(p, eY))
end

"""
    girar_x(p, theta) -> p′

Giro activo de ángulo θ alrededor de +x (regla de la mano derecha) del
vector físico p: p′ = R_x(θ) p, con R_x = [1 0 0; 0 c −s; 0 s c].
"""
girar_x(p, θ) = [p[1], cos(θ) * p[2] - sin(θ) * p[3], sin(θ) * p[2] + cos(θ) * p[3]]

"""Giro antihorario de ángulo θ de un punto (X, Y) del plano 2D."""
girar_2d(q, θ) = (cos(θ) * q[1] - sin(θ) * q[2], sin(θ) * q[1] + cos(θ) * q[2])

# ---------------------------------------------------------------------------
# B-22 · Brazo inclinado α, empotrado en el eje, con pesos verticales
# ---------------------------------------------------------------------------

"""
    b22(; L, alpha, E, A, I, P, s, x, Fz = 0.0) -> NamedTuple

Brazo recto de longitud L, empotrado en el eje de seguimiento (origen) y
orientado según (cos α, sen α) en el sistema 2D (X₂D = −z, Y₂D = y),
alejándose del eje (ADR-012 §4). Pesos verticales P (fuerza física
(0, −P, 0)) en las abscisas s_k (m, a lo largo del brazo) y, opcionalmente,
una fuerza horizontal física (0, 0, Fz) en la punta (según z; en 2D,
(−Fz, 0)).

Cada carga se descompone en ejes locales: transversal P_t (positiva hacia
−ȳ) y axial P_a (positiva hacia −x̄, hacia el eje). Peso: P_t = P cos α,
P_a = P sen α. Fuerza Fz: P_t = −Fz sen α, P_a = Fz cos α.

Superposición de voladizos, en las abscisas x:
- v̄(x) = −Σ P_t·[x ≤ a: x²(3a − x); x > a: a²(3x − a)]/(6EI);
- φ(x) = −Σ P_t·[x ≤ a: x(2a − x); x > a: a²]/(2EI);
- ū(x) = −Σ P_a·min(x, a)/(EA);
- en el tramo que empieza en x: N = −Σ_{a>x} P_a, V = −Σ_{a>x} P_t,
  M(x) = −Σ_{a>x} P_t (a − x); con solo pesos, M en el empotramiento es
  −Σ P d_k, con d_k = a_k cos α el brazo horizontal.
Reacciones en el empotramiento (2D): R = −Σ F y momento −Σ (X F_Y − Y F_X)
(antihorario > 0). Desplazamientos en globales: u_X = ū cos α − v̄ sen α,
u_Y = ū sen α + v̄ cos α; en físicos, u_y = u_Y, u_z = −u_X.
"""
function b22(; L, alpha, E, A, I, P, s, x, Fz = 0.0)
    c, sn = cos(alpha), sin(alpha)
    cargas = [(a, P * c, P * sn) for a in s]                 # (abscisa, P_t, P_a)
    Fz != 0 && push!(cargas, (L, -Fz * sn, Fz * c))
    v(ξ) = -sum(Pt * (ξ <= a ? ξ^2 * (3a - ξ) : a^2 * (3ξ - a)) for (a, Pt, _) in cargas) / (6 * E * I)
    φ(ξ) = -sum(Pt * (ξ <= a ? ξ * (2a - ξ) : a^2) for (a, Pt, _) in cargas) / (2 * E * I)
    u(ξ) = -sum(Pa * min(ξ, a) for (a, _, Pa) in cargas) / (E * A)
    tramo(f, ξ) = sum((a > ξ + 1e-12 * L ? f(a, Pt, Pa) : 0.0) for (a, Pt, Pa) in cargas)
    vb, φb, ub = v.(x), φ.(x), u.(x)
    uX = ub .* c .- vb .* sn
    uY = ub .* sn .+ vb .* c
    RM = sum(P * a * c for a in s) - Fz * L * sn
    return (v = vb, phi = φb, u = ub, u_X = uX, u_Y = uY, u_y = uY, u_z = -uX,
            N_tramo = [-tramo((a, Pt, Pa) -> Pa, ξ) for ξ in x],
            V_tramo = [-tramo((a, Pt, Pa) -> Pt, ξ) for ξ in x],
            M = [-tramo((a, Pt, Pa) -> Pt * (a - ξ), ξ) for ξ in x],
            M_empotramiento = -RM,
            salto_V = P * c,
            V_punta = -sum(Pt for (a, Pt, _) in cargas if a >= L * (1 - 1e-12)),
            R = (X = Fz, Y = P * length(s), M = RM),
            delta_normal_punta = sum(Pt * a^2 * (3L - a) for (a, Pt, _) in cargas) / (6 * E * I))
end

end # module AnaliticaPorticos
