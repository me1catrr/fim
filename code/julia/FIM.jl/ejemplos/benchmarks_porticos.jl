# B-14 (pórtico con dintel rígido como caso límite), B-22 (brazo inclinado
# en el plano y–z, ADR-012) y B-23 (conectividad invertida) resueltos con
# FIM.jl, y su contraste con la referencia analítica, que se recibe como dato.
#
# Requiere haber incluido antes ejemplos/benchmarks_basicos.jl
# (`contraste`, `booleana`, `tolerancias_benchmark`, `comprobaciones_comunes`,
# VI, VR, CI) y ejemplos/benchmarks_distribuidas.jl (`cota_bloque_u`).
#
# Clasificación (como en N2a y N2b):
# - B-14 es hiperestático: desplazamientos, giros, momentos y reacciones
#   verticales dependen del reparto de rigideces (k) y son verificación
#   independiente; las reacciones horizontales y el cortante de los pilares
#   (H/2 por estática y simetría, sin depender de k: lo detectó el
#   metatest), los axiles del modelo y la igualdad de desplazamientos de los
#   dos nudos superiores son consistencia interna. Que el reparto sea H/2 es
#   consecuencia de la SIMETRÍA DEL MODELO (pilares iguales): con pilares
#   distintos, V y las reacciones horizontales dependerían de las rigideces. Metatests: duplicar Ib, o E
#   de los dos pilares, solo en el motor (conservan la simetría y cambian k);
#   un E uniforme no sirve, porque K y los momentos son homogéneos en E.
# - B-22 es isostático: solo los desplazamientos y giros (en 2D, en locales
#   y en físicos) son verificación independiente; esfuerzos y reacciones
#   salen de la estática. Metatests: E perturbado en el primer elemento; la
#   vuelta a físicos mutada (z = +X₂D); y el mapeo mutado en todo el camino
#   del motor (geometría, cargas y vuelta con X₂D = +z), un espejo
#   coherente que no altera u_y ni u_z pero sí v̄, φ y θ_x.
# - B-23 (conectividad invertida) contrasta con la misma analítica: N y V
#   iguales, M con el signo cambiado y la misma fibra traccionada en globales.

using FIM
using LinearAlgebra: dot

"""
    cotas_esfuerzos_elemento(ex, ey, Ub_e; E, I, xs) -> (V, M)

Cota del redondeo de V y M en los puntos `xs` de un elemento de cualquier
orientación: la escala de error de sus desplazamientos globales `Ub_e`
(`cota_bloque_u`) se lleva a locales con |T| y se propaga con los
|coeficientes| de Hermite (sin carga en el vano).
"""
function cotas_esfuerzos_elemento(ex, ey, Ub_e; E, I, xs)
    L, _, _ = geometria_barra2d(ex, ey)
    Ul = abs.(transformacion_viga2d(ex, ey)) * Ub_e
    v1, φ1, v2, φ2 = Ul[2], Ul[3], Ul[5], Ul[6]
    M = [E * I / L^2 * (abs(-6 + 12ξ / L) * v1 + L * abs(-4 + 6ξ / L) * φ1 + abs(6 - 12ξ / L) * v2 +
                        L * abs(-2 + 6ξ / L) * φ2) for ξ in xs]
    V = fill(E * I / L^3 * (12v1 + 6L * φ1 + 12v2 + 6L * φ2), length(xs))
    return (; V, M)
end

# ---------------------------------------------------------------------------
# B-14 · Pórtico de un vano
# ---------------------------------------------------------------------------

const DATOS_B14 = (h = 3.0, b = 6.0, E = 210e9, Ic = 8e-5, Ac = 5e-3, Ib = 2.4e-4, Ab = 8e-3, H = 2.0e4)
const HIPOTESIS_B14 = ["pequeños desplazamientos", "material elástico lineal", "Euler–Bernoulli",
                       "pilares empotrados en la base y unidos rígidamente al dintel",
                       "pilares axialmente rígidos: u_Y de los nudos superiores impedido",
                       "carga horizontal H repartida en H/2 en cada nudo superior (el dintel no trabaja a axil)"]

function resolver_b14(; h, b, E, Ic, Ac, Ib, Ab, H, fIb = 1.0, fEc = 1.0)
    #region b14
    coord = [0.0 0.0; 0.0 h; b h; b 0.0]     # 1 base izq., 2 cabeza izq., 3 cabeza der., 4 base der.
    gdl = numerar_gdl(4, 3)
    elementos = ((1, 2), (2, 3), (4, 3))      # pilares de la base a la cabeza; dintel de 2 a 3
    props = ((E = fEc * E, A = Ac, I = Ic), (E = E, A = Ab, I = fIb * Ib), (E = fEc * E, A = Ac, I = Ic))
    K = zeros(12, 12)
    for (el, p) in zip(elementos, props)
        ex, ey = coordenadas_elemento(coord, el)
        ensamblar!(K, gdl_elemento(gdl, el), rigidez_viga2d(ex, ey; E = p.E, A = p.A, I = p.I))
    end
    f = zeros(12)
    f[gdl[2, 1]] = H / 2; f[gdl[3, 1]] = H / 2
    prescritos = sort(vcat(gdl[1, :], gdl[4, :], gdl[2, 2], gdl[3, 2]))
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, el)..., u[gdl_elemento(gdl, el)];
                            E = p.E, A = p.A, I = p.I) for (el, p) in zip(elementos, props)]
    #endregion
    return (; coord, gdl, elementos, props, K, f, u, r, esf, prescritos,
            diagnostico = diagnosticar_rigidez(K, prescritos))
end

tolerancias_b14(sol; h, E, Ic, H, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(H) * h^3 / (24 * E * Ic),
                          giro = abs(H) * h^2 / (24 * E * Ic), fuerza = abs(H), momento = abs(H) * h)

function comprobar_b14(sol, ref; h, b, E, Ic, H, kw...)
    t = tolerancias_b14(sol; h, E, Ic, H)
    rtol = t.rtol
    g = sol.gdl
    Ub = cota_bloque_u(sol)
    cot = [cotas_esfuerzos_elemento(coordenadas_elemento(sol.coord, el)..., Ub[gdl_elemento(g, el)];
                                    E = p.E, I = p.I, xs = s.x)
           for (el, p, s) in zip(sol.elementos, sol.props, sol.esf)]
    cota_r = abs.(sol.K) * Ub .+ abs.(sol.f)
    pil = (1, 3)
    Mpil = reduce(vcat, [sol.esf[e].M for e in pil]); cMp = reduce(vcat, [cot[e].M for e in pil])
    c = NamedTuple[
        contraste("desplazamientos horizontales de los nudos superiores frente a Δ = H/K", VI,
                  sol.u[[g[2, 1], g[3, 1]]], fill(ref.Delta, 2); atol = t.atol_desplazamiento, rtol),
        contraste("giros de los nudos superiores frente a θ = −(6Δ/h)/(4 + 6k)", VI,
                  sol.u[[g[2, 3], g[3, 3]]], fill(ref.theta, 2); atol = t.atol_giro, rtol),
        contraste("rigidez lateral H/Δ frente a (24EIc/h³)(1 + 6k)/(4 + 6k) (= contraste de Δ)", VR,
                  H / sol.u[g[2, 1]], ref.K; atol = 0.0, rtol = 10rtol),
        contraste("M de los pilares (base y cabeza) frente a la pendiente-deflexión", VI, Mpil,
                  repeat([ref.M_pilar.base, ref.M_pilar.cabeza], 2); atol = rtol .* cMp .+ t.atol_momento, rtol),
        contraste("M del dintel (extremos) frente a ∓6EIbθ/b", VI, sol.esf[2].M, [ref.M_dintel.i, ref.M_dintel.j];
                  atol = rtol .* cot[2].M .+ t.atol_momento, rtol),
        contraste("V de los pilares = −H/2 (estática y simetría del modelo; no depende de k)", CI, [sol.esf[1].V[1], sol.esf[3].V[1]],
                  fill(ref.V_pilar, 2); atol = rtol .* [cot[1].V[1], cot[3].V[1]] .+ t.atol_fuerza, rtol),
        contraste("reacciones verticales en cabeza frente a ∓12EIbθ/b²", VI, sol.r[[g[2, 2], g[3, 2]]],
                  [ref.R_cabeza_Y.izquierda, ref.R_cabeza_Y.derecha]; atol = rtol .* cota_r[[g[2, 2], g[3, 2]]], rtol),
        contraste("momentos de reacción en las bases frente a M_b", VI, sol.r[[g[1, 3], g[4, 3]]],
                  fill(ref.R_base.M, 2); atol = rtol .* cota_r[[g[1, 3], g[4, 3]]], rtol),
        contraste("reacciones horizontales en las bases = −H/2 (estática y simetría del modelo)", CI, sol.r[[g[1, 1], g[4, 1]]],
                  fill(ref.R_base.X, 2); atol = rtol .* cota_r[[g[1, 1], g[4, 1]]], rtol),
        contraste("los dos nudos superiores se desplazan igual (dintel sin axil)", CI, sol.u[g[3, 1]], sol.u[g[2, 1]];
                  atol = t.atol_desplazamiento, rtol),
        contraste("axil de los elementos nulo en el modelo (pilares sin acortamiento por el apoyo de cabeza; el axil físico ∓12EIbθ/b² lo dan esos apoyos)",
                  CI, [s.N[1] for s in sol.esf], zeros(3); atol = t.atol_fuerza, rtol = 0.0),
        booleana("el pórtico se desplaza hacia +X y los nudos giran en sentido horario", "signos",
                 sol.u[g[2, 1]] > 0 && sol.u[g[2, 3]] < 0)]
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord, gdl_phi = g[:, 3]))
    return c
end

# ---------------------------------------------------------------------------
# B-22 y B-23 · Brazo inclinado en el plano y–z con pesos verticales
# ---------------------------------------------------------------------------

# ADR-012 §4 (datos): brazo de 2,8 m a 25° ascendente, dos pesos de 1200 N en
# la mitad y en la punta, E = 210 GPa, A = 4·10⁻³ m², I = 2·10⁻⁵ m⁴ (script
# original de la verificación, recuperado por la coordinadora en el PR #19).
# Resultados de esa verificación: M_emp = −4567,8 N·m; flecha normal en la
# punta 2,487·10⁻³ m.
const DATOS_B22 = (L = 2.8, alpha = deg2rad(25), E = 210e9, A = 4e-3, I = 2e-5, P = 1200.0, n = 4)
const HIPOTESIS_B22 = ["pequeños desplazamientos", "material elástico lineal", "Euler–Bernoulli con axil",
                       "brazo empotrado en el eje de seguimiento y orientado alejándose de él (ADR-012 §4)",
                       "pesos verticales concentrados en la mitad y en la punta", "sin pandeo (axil pequeño)"]

"""
    resolver_b22(; L, alpha, E, A, I, P, n, Fz = 0.0, invertir = false, fE1 = 1.0, mutacion = :ninguna)

Brazo del plano y–z: la geometría se define en coordenadas físicas
(y = s sen α, z = −s cos α) y se pasa al sistema 2D con `coordenadas_2d`;
los pesos (0, −P, 0) con `desplazamientos_2d`, y los resultados vuelven a
físicos con `desplazamientos_fisicos` (B-21). Las FUERZAS se transforman con
las mismas funciones que los desplazamientos: (F_y, F_z, M_x) ↦
(F_X, F_Y, M) = (−F_z, F_y, M_x). `Fz` es una fuerza física según z en la
punta (en 2D, (−Fz, 0)). `invertir = true` define cada elemento de j a i
(B-23). Mutaciones (solo en los metatests): `:mapeo_z` usa z = +X₂D al
volver a físicos; `:mapeo_espejo` usa X₂D = +z en la geometría, las cargas
y la vuelta. `n` debe ser par (hay un peso en la mitad del brazo).
"""
function resolver_b22(; L, alpha, E, A, I, P, n, Fz = 0.0, invertir = false, fE1 = 1.0, mutacion = :ninguna)
    iseven(n) || throw(ArgumentError("n = $n: debe ser par para que haya un nudo en la mitad del brazo (peso en L/2)"))
    mutacion in (:ninguna, :mapeo_z, :mapeo_espejo) || throw(ArgumentError("mutación desconocida: $mutacion"))
    a2d(y, z) = mutacion === :mapeo_espejo ? (Float64(z), Float64(y)) : coordenadas_2d(y, z)
    f2d(Fy, Fz_, M) = mutacion === :mapeo_espejo ? (Float64(Fz_), Float64(Fy), Float64(M)) :
                      desplazamientos_2d(Fy, Fz_, M)
    afis(uX, uY, φ) = mutacion === :mapeo_espejo ? (Float64(uY), Float64(uX), Float64(φ)) :
                      desplazamientos_fisicos(uX, uY, φ)
    #region b22
    s_ = collect(range(0.0, L; length = n + 1))
    fisicas = [(s * sin(alpha), -s * cos(alpha)) for s in s_]          # (y, z) de cada nudo
    coord = reduce(vcat, [collect(a2d(y, z))' for (y, z) in fisicas])
    gdl = numerar_gdl(n + 1, 3)
    elementos = [invertir ? (e + 1, e) : (e, e + 1) for e in 1:n]
    Es = [e == 1 ? fE1 * E : E for e in 1:n]
    K = zeros(3(n + 1), 3(n + 1))
    for (e, el) in enumerate(elementos)
        ex, ey = coordenadas_elemento(coord, el)
        ensamblar!(K, gdl_elemento(gdl, el), rigidez_viga2d(ex, ey; E = Es[e], A = A, I = I))
    end
    f = zeros(3(n + 1))
    cargados = [findfirst(≈(L / 2), s_), n + 1]                         # mitad y punta
    for k in cargados
        f[gdl[k, :]] .+= f2d(-P, 0.0, 0.0)                              # peso (0, −P, 0) en físicos
    end
    f[gdl[n+1, :]] .+= f2d(0.0, Fz, 0.0)                                # fuerza (0, 0, Fz) en la punta
    u, r = resolver(K, f, gdl[1, :]; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, el)..., u[gdl_elemento(gdl, el)];
                            E = Es[e], A = A, I = I) for (e, el) in enumerate(elementos)]
    fis = [afis(u[gdl[k, :]]...) for k in 1:n+1]                       # (u_y, u_z, θ_x)
    #endregion
    if mutacion === :mapeo_z
        fis = [(uy, -uz, θ) for (uy, uz, θ) in fis]                     # z = +X₂D (error)
    end
    T = transformacion_viga2d(coord[1:2, 1], coord[1:2, 2])[1:3, 1:3]
    ul = reduce(hcat, [T * u[gdl[k, :]] for k in 1:n+1])'               # (ū, v̄, φ) locales del brazo
    return (; s = s_, coord, gdl, elementos, Es, K, f, u, r, esf, fis, ul, cargados,
            prescritos = gdl[1, :], invertir, diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end

tolerancias_b22(sol; L, E, I, A, P, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(P) * L^3 / (E * I),
                          giro = abs(P) * L^2 / (E * I), axil = abs(P) * L / (E * A),
                          fuerza = abs(P), momento = abs(P) * L)

function comprobar_b22(sol, ref; L, alpha, E, I, A, P, kw...)
    t = tolerancias_b22(sol; L, E, I, A, P)
    rtol = t.rtol
    g = sol.gdl
    n = length(sol.esf)
    Ub = cota_bloque_u(sol)
    cot = [cotas_esfuerzos_elemento(coordenadas_elemento(sol.coord, el)..., Ub[gdl_elemento(g, el)];
                                    E = sol.Es[e], I = I, xs = sol.esf[e].x) for (e, el) in enumerate(sol.elementos)]
    cota_r = abs.(sol.K) * Ub .+ abs.(sol.f)
    # Esfuerzos referidos al tramo del brazo [s_e, s_e+1] (de dentro afuera).
    # Con la conectividad invertida, x̄ va de fuera adentro: N y V iguales y
    # M(x̄) = −M_directo(L_e − x̄) (ADR-012 §4).
    sg = sol.invertir ? -1.0 : 1.0
    Mi = [sol.invertir ? sg * sol.esf[e].M[2] : sol.esf[e].M[1] for e in 1:n]    # M en el extremo interior
    cMi = [sol.invertir ? cot[e].M[2] : cot[e].M[1] for e in 1:n]
    Ns = [s.N[1] for s in sol.esf]; Vs = [s.V[1] for s in sol.esf]
    cV = [c_.V[1] for c_ in cot]
    sufijo = sol.invertir ? " (conectividad invertida)" : ""
    c = NamedTuple[
        contraste("flechas normales nodales v̄ frente a la superposición de voladizos", VI, sol.ul[:, 2], ref.v;
                  atol = t.atol_desplazamiento, rtol),
        contraste("giros nodales frente a la superposición de voladizos", VI, sol.ul[:, 3], ref.phi;
                  atol = t.atol_giro, rtol),
        contraste("desplazamientos axiles nodales ū frente a −ΣP sen α·min(x, a)/(EA)", VI, sol.ul[:, 1], ref.u;
                  atol = t.atol_axil, rtol),
        contraste("desplazamientos físicos u_y de los nudos (B-21)", VI, [f_[1] for f_ in sol.fis], ref.u_y;
                  atol = t.atol_desplazamiento, rtol),
        contraste("desplazamientos físicos u_z de los nudos (B-21)", VI, [f_[2] for f_ in sol.fis], ref.u_z;
                  atol = t.atol_desplazamiento, rtol),
        contraste("giros físicos θ_x de los nudos (B-21)", VI, [f_[3] for f_ in sol.fis], ref.phi;
                  atol = t.atol_giro, rtol),
        contraste("N por tramos = −ΣP sen α (estática)" * sufijo, CI, Ns, ref.N_tramo[1:n];
                  atol = t.atol_fuerza, rtol),
        contraste("V por tramos = −ΣP cos α (estática)" * sufijo, CI, Vs, ref.V_tramo[1:n];
                  atol = rtol .* cV .+ t.atol_fuerza, rtol),
        contraste("M en el extremo interior de cada tramo (estática; signo según i→j)" * sufijo, CI,
                  sg .* Mi, sg .* ref.M[1:n]; atol = rtol .* cMi .+ t.atol_momento, rtol),
        contraste("M en el empotramiento = −ΣP d (estática)" * sufijo, CI, sg * Mi[1], sg * ref.M_empotramiento;
                  atol = rtol * cMi[1] + t.atol_momento, rtol),
        contraste("salto de V en el nudo cargado de la mitad = P cos α (estática)", CI,
                  Vs[sol.cargados[1]] - Vs[sol.cargados[1]-1], ref.salto_V; atol = rtol * 2maximum(cV) + t.atol_fuerza, rtol),
        contraste("reacciones del empotramiento (R_X, R_Y, M) (estática)", CI, sol.r[g[1, :]], [ref.R.X, ref.R.Y, ref.R.M];
                  atol = rtol .* cota_r[g[1, :]] .+ t.atol_fuerza .* [1, 1, L], rtol),
        contraste("dM/dx̄ = −V en cada elemento" * sufijo, CI,
                  [(s_.M[2] - s_.M[1]) / s_.x[2] for s_ in sol.esf], -Vs;
                  atol = rtol .* (cV .+ [(c_.M[1] + c_.M[2]) / s_.x[2] for (c_, s_) in zip(cot, sol.esf)]) .+ t.atol_fuerza, rtol),
        contraste("M = 0 en la punta (extremo libre)", "contorno", sol.esf[n].M[sol.invertir ? 1 : 2], 0.0;
                  atol = rtol * cot[n].M[sol.invertir ? 1 : 2] + t.atol_momento, rtol = 0.0),
        contraste("V junto a la punta = carga transversal de la punta (contorno natural)", "contorno",
                  Vs[n], ref.V_punta; atol = rtol * cV[n] + t.atol_fuerza, rtol),
        booleana("brazo comprimido (N < 0) por los pesos", "signos", all(<(0), Ns) || ref.R.X != 0),
        booleana("la punta baja (u_y < 0)", "signos", sol.fis[end][1] < 0)]
    # Fibra traccionada en globales (dirección −signo(M)·ȳ): no depende del
    # sentido del elemento (ADR-012 §4).
    yb = [-sin(alpha), cos(alpha)] .* (sol.invertir ? -1 : 1)
    fibra = [-sign(sol.esf[e].M[sol.invertir ? 2 : 1]) .* yb for e in 1:n]
    push!(c, booleana("fibra traccionada en el empotramiento: la superior del brazo (+ȳ del sentido directo)",
                      "signos", fibra[1] ≈ [-sin(alpha), cos(alpha)]))
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord, gdl_phi = g[:, 3]))
    return c
end

# ---------------------------------------------------------------------------
# Escritura de las referencias JSON (la usan los generadores)
# ---------------------------------------------------------------------------

"""
    amplificacion_bloque_momentos(sol, Es, I_de) -> Float64

Amplificación por bloques del redondeo de M y V recuperados:
max(cotas)/max(|M|, |V|) sobre todos los elementos, con `Es[e]` el módulo y
`I_de(e)` la inercia del elemento e. Multiplica el κ declarado para la
reproducibilidad.
"""
function amplificacion_bloque_momentos(sol, Es, I_de)
    Ub = cota_bloque_u(sol)
    cotas = Float64[]; Ms = Float64[]
    for (e, el) in enumerate(sol.elementos)
        c = cotas_esfuerzos_elemento(coordenadas_elemento(sol.coord, el)..., Ub[gdl_elemento(sol.gdl, el)];
                                     E = Es[e], I = I_de(e), xs = sol.esf[e].x)
        append!(cotas, c.M); append!(cotas, c.V); append!(Ms, abs.(sol.esf[e].M)); append!(Ms, abs.(sol.esf[e].V))
    end
    return max(maximum(cotas) / maximum(Ms), 1.0)
end
