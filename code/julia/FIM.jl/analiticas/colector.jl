# Soluciones ANALÍTICAS de N3 (colector): B-25 (voladizo inclinado con peso
# propio y pesos), propiedades de secciones y centro de gravedad
# (planificacion/benchmarks.md, especificación del colector §3–§5).
#
# Independientes del motor: este fichero no carga FIM ni usa ninguna de sus
# funciones; solo aritmética de Base. Lo comprueba un test.
#
# Signos: esfuerzos según ADR-010; sistema computacional 2D de ADR-012
# (X₂D = −z, Y₂D = y); reacciones como acciones del apoyo sobre la
# estructura (momento antihorario > 0).

module AnaliticaColector

# ---------------------------------------------------------------------------
# B-25 · Voladizo inclinado con peso propio y pesos verticales
# ---------------------------------------------------------------------------

"""
    b25(; L, beta, E, A, I, q, cargas, x, tol = 1e-12) -> NamedTuple

Voladizo recto de longitud L, empotrado en el origen y orientado según
x̄ = (cos β, sen β) en el sistema 2D (β = α para el brazo de la derecha y
β = π − α para el de la izquierda, alejándose del eje; ADR-012 §4). Cargas
verticales hacia abajo: peso propio uniforme q [N/m de brazo] y pesos
concentrados `cargas = [(a_k, P_k), …]` (abscisa a lo largo del brazo, N).

Cada carga vertical se descompone en ejes locales: transversal (positiva
hacia −ȳ) P_t = P cos β, q_t = q cos β; axial (positiva hacia −x̄, hacia el
empotramiento) P_a = P sen β, q_a = q sen β.

Superposición de voladizos (B-05, B-08, B-09), en las abscisas x:

- carga uniforme: v̄ = −q_t x²(6L² − 4Lx + x²)/(24EI),
  φ = −q_t x(3L² − 3Lx + x²)/(6EI), ū = −q_a (Lx − x²/2)/(EA);
- carga puntual en a: v̄ = −P_t·[x ≤ a: x²(3a − x); x > a: a²(3x − a)]/(6EI),
  φ = −P_t·[x ≤ a: x(2a − x); x > a: a²]/(2EI), ū = −P_a min(x, a)/(EA).

Esfuerzos (ADR-010) en la sección ξ, con las cargas puntuales situadas en
(ξ, L] (`lado = :derecha`, sección justo a la derecha de ξ) o en [ξ, L]
(`lado = :izquierda`):

    N = −q_a (L − ξ) − Σ P_a,   V = −q_t (L − ξ) − Σ P_t,
    M = −q_t (L − ξ)²/2 − Σ P_t (a − ξ),

que cumplen dN/dξ = q_a = −qx, dV/dξ = q_t = −qy y dM/dξ = −V. En el
empotramiento: M = −cos β·[qL²/2 + Σ P_k a_k].

Energía de deformación exacta por Clapeyron: U = ½·(trabajo de las cargas
con los desplazamientos exactos), con las integrales cerradas de v̄ y ū.
"""
function b25(; L, beta, E, A, I, q, cargas, x, tol = 1e-12)
    c, s = cos(beta), sin(beta)
    EI, EA = E * I, E * A
    qt, qa = q * c, q * s
    pt = [(a, P * c, P * s) for (a, P) in cargas]               # (a, P_t, P_a)
    vq(ξ) = -qt * ξ^2 * (6L^2 - 4L * ξ + ξ^2) / (24EI)
    φq(ξ) = -qt * ξ * (3L^2 - 3L * ξ + ξ^2) / (6EI)
    uq(ξ) = -qa * (L * ξ - ξ^2 / 2) / EA
    vP(ξ, a, Pt) = -Pt * (ξ <= a ? ξ^2 * (3a - ξ) : a^2 * (3ξ - a)) / (6EI)
    φP(ξ, a, Pt) = -Pt * (ξ <= a ? ξ * (2a - ξ) : a^2) / (2EI)
    uP(ξ, a, Pa) = -Pa * min(ξ, a) / EA
    v(ξ) = vq(ξ) + sum((vP(ξ, a, Pt) for (a, Pt, _) in pt); init = 0.0)
    φ(ξ) = φq(ξ) + sum((φP(ξ, a, Pt) for (a, Pt, _) in pt); init = 0.0)
    u(ξ) = uq(ξ) + sum((uP(ξ, a, Pa) for (a, _, Pa) in pt); init = 0.0)
    dentro(a, ξ, lado) = lado === :derecha ? a > ξ + tol * L : a >= ξ - tol * L
    N(ξ, lado) = -qa * (L - ξ) - sum((Pa for (a, _, Pa) in pt if dentro(a, ξ, lado)); init = 0.0)
    V(ξ, lado) = -qt * (L - ξ) - sum((Pt for (a, Pt, _) in pt if dentro(a, ξ, lado)); init = 0.0)
    M(ξ, lado) = -qt * (L - ξ)^2 / 2 - sum((Pt * (a - ξ) for (a, Pt, _) in pt if dentro(a, ξ, lado)); init = 0.0)
    # Integrales cerradas de v̄ y ū sobre [0, L] (para Clapeyron).
    int_vq = -qt * L^5 / (20EI)
    int_uq = -qa * L^3 / (3EA)
    int_vP(a, Pt) = -Pt * (3a^4 / 4 + a^2 * (3 * (L^2 - a^2) / 2 - a * (L - a))) / (6EI)
    int_uP(a, Pa) = -Pa * (a^2 / 2 + a * (L - a)) / EA
    int_v = int_vq + sum((int_vP(a, Pt) for (a, Pt, _) in pt); init = 0.0)
    int_u = int_uq + sum((int_uP(a, Pa) for (a, _, Pa) in pt); init = 0.0)
    trabajo = -qt * int_v - qa * int_u - sum((Pt * v(a) + Pa * u(a) for (a, Pt, Pa) in pt); init = 0.0)
    vb, φb, ub = v.(x), φ.(x), u.(x)
    uX = ub .* c .- vb .* s
    uY = ub .* s .+ vb .* c
    Ptot = q * L + sum((P for (_, P) in cargas); init = 0.0)
    Memp = -c * (q * L^2 / 2 + sum((P * a for (a, P) in cargas); init = 0.0))
    return (q_t = qt, q_a = qa,
            v = vb, phi = φb, u = ub, u_X = uX, u_Y = uY, u_y = uY, u_z = -uX,
            N = N, V = V, M = M,
            M_empotramiento = Memp,
            V_empotramiento = -c * Ptot, N_empotramiento = -s * Ptot,
            R = (X = 0.0, Y = Ptot, M = -Memp),
            delta_normal_punta = -v(L), giro_punta = φ(L), u_axil_punta = u(L),
            U = trabajo / 2)
end

# ---------------------------------------------------------------------------
# Secciones: fórmulas cerradas
# ---------------------------------------------------------------------------

"""Rectángulo macizo b × h (h en el plano de flexión): A = bh, I = bh³/12."""
rectangulo(b, h) = (A = b * h, I = b * h^3 / 12, I_z = h * b^3 / 12, y_G = h / 2, W_el = b * h^2 / 6)

"""
Tubo rectangular de esquinas vivas: A = bh − (b − 2t)(h − 2t),
I = [bh³ − (b − 2t)(h − 2t)³]/12.
"""
function tubo_rectangular(b, h, t)
    bi, hi = b - 2t, h - 2t
    I = (b * h^3 - bi * hi^3) / 12
    return (A = b * h - bi * hi, I = I, I_z = (h * b^3 - hi * bi^3) / 12, y_G = h / 2, W_el = 2I / h)
end

"""
Perfil en I simétrico con acuerdos de radio r (fórmula cerrada):

    A = 2b t_f + (h − 2t_f) t_w + (4 − π) r²,
    I = [b h³ − (b − t_w)(h − 2t_f)³]/12 + 4·[d² a_r − 2d S_r + I_r],

con d = h/2 − t_f (distancia del centroide a la cara interior del ala) y,
para cada enjuta (cuadrado r × r menos un cuarto de círculo) medida desde
la cara del ala: a_r = (1 − π/4) r², S_r = (5/6 − π/4) r³ e
I_r = (1 − 5π/16) r⁴. Respecto del eje débil (vertical, por el alma), con
las enjutas a t_w/2 + ζ del eje y las mismas constantes medidas desde la
cara del alma:

    I_z = 2 t_f b³/12 + (h − 2t_f) t_w³/12 + 4·[(t_w/2)² a_r + t_w S_r + I_r].
"""
function doble_t(h, b, tw, tf, r)
    d = h / 2 - tf
    ar, Sr, Ir = (1 - π / 4) * r^2, (5 / 6 - π / 4) * r^3, (1 - 5π / 16) * r^4
    I = (b * h^3 - (b - tw) * (h - 2tf)^3) / 12 + 4 * (d^2 * ar - 2d * Sr + Ir)
    Iz = 2tf * b^3 / 12 + (h - 2tf) * tw^3 / 12 + 4 * ((tw / 2)^2 * ar + tw * Sr + Ir)
    return (A = 2b * tf + (h - 2tf) * tw + (4 - π) * r^2, I = I, I_z = Iz, y_G = h / 2, W_el = 2I / h)
end

# ---------------------------------------------------------------------------
# Secciones: integración exacta sobre polígonos (teorema de Green)
# ---------------------------------------------------------------------------

"""
    propiedades_poligono(u, v) -> (A, u_G, v_G, I, I_u)

Área, ordenada del centroide y momento de inercia respecto del eje
horizontal por el centroide de un polígono simple de vértices (u_i, v_i)
recorrido en sentido antihorario (horario: valores con el signo cambiado),
con las fórmulas exactas de Green:

    A = ½ Σ c_i,   ∫v dA = ⅙ Σ (v_i + v_{i+1}) c_i,
    ∫v² dA = (1/12) Σ (v_i² + v_i v_{i+1} + v_{i+1}²) c_i,   c_i = u_i v_{i+1} − u_{i+1} v_i,

y sus análogas en u (∫u dA, ∫u² dA); `I_u` es la inercia respecto del eje
vertical por el centroide.
"""
function propiedades_poligono(u, v)
    n = length(u)
    A = 0.0; S = 0.0; J = 0.0; Su = 0.0; Ju = 0.0
    for i in 1:n
        j = i == n ? 1 : i + 1
        c = u[i] * v[j] - u[j] * v[i]
        A += c / 2
        S += (v[i] + v[j]) * c / 6
        J += (v[i]^2 + v[i] * v[j] + v[j]^2) * c / 12
        Su += (u[i] + u[j]) * c / 6
        Ju += (u[i]^2 + u[i] * u[j] + u[j]^2) * c / 12
    end
    vG, uG = S / A, Su / A
    return (A = A, u_G = uG, v_G = vG, I = J - A * vG^2, I_u = Ju - A * uG^2)
end

"""
    contorno_doble_t(h, b, tw, tf, r; segmentos) -> (u, v)

Contorno antihorario de un perfil en I con los cuatro acuerdos aproximados
por `segmentos` cuerdas cada uno (polígono inscrito: error O(1/segmentos²)).
Fibra inferior en v = 0, eje de simetría en u = 0.
"""
function contorno_doble_t(h, b, tw, tf, r; segmentos)
    u = Float64[]; v = Float64[]
    p(a, c) = (push!(u, a); push!(v, c))
    arco(cu, cv, t0, t1) = for k in 0:segmentos
        t = t0 + (t1 - t0) * k / segmentos
        p(cu + r * cos(t), cv + r * sin(t))
    end
    a = tw / 2 + r
    p(-b / 2, 0.0); p(b / 2, 0.0); p(b / 2, tf)
    arco(a, tf + r, -π / 2, -π)                    # acuerdo inferior derecho
    arco(a, h - tf - r, π, π / 2)                  # acuerdo superior derecho
    p(b / 2, h - tf); p(b / 2, h); p(-b / 2, h); p(-b / 2, h - tf)
    arco(-a, h - tf - r, π / 2, 0.0)               # acuerdo superior izquierdo
    arco(-a, tf + r, 0.0, -π / 2)                  # acuerdo inferior izquierdo
    p(-b / 2, tf)
    return (u, v)
end

# ---------------------------------------------------------------------------
# Parábola del reflector
# ---------------------------------------------------------------------------

"""
Longitud de arco de η = ξ²/(4f) entre 0 y ξ por la regla de Simpson
compuesta con `m` subintervalos (par): error O(m⁻⁴). Contraste numérico
independiente de la fórmula cerrada.
"""
function arco_parabola_simpson(xi, f; m = 2000)
    h = xi / m
    g(t) = sqrt(1 + (t / (2f))^2)
    return h / 3 * (g(0.0) + g(xi) + sum((isodd(k) ? 4 : 2) * g(k * h) for k in 1:m-1))
end

"""
Constante de torsión de un rectángulo alargado a × c (a ≫ c) por el
desarrollo asintótico de la serie de Saint-Venant, con la suma cerrada
Σ_{n impar} 1/n⁵ = (31/32) ζ(5):

    I_t ≈ (a c³/3)·[1 − (192/π⁵)(31/32) ζ(5)·(c/a)],

exacto salvo términos del orden de e^(−π a/c). ζ(5) = 1,0369277551433699…
"""
torsion_rectangulo_alargado(a, c) = a * c^3 / 3 * (1 - 192 / π^5 * (31 / 32) * 1.0369277551433699 * c / a)

end # module AnaliticaColector
