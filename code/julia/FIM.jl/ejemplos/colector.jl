# N3 · Ejemplos del colector resueltos con FIM: B-25 (voladizo inclinado con
# peso propio y pesos verticales).
#
# Requiere benchmarks_basicos.jl, benchmarks_distribuidas.jl y
# benchmarks_porticos.jl (contrastes, cota_bloque_u, cotas_esfuerzos_elemento).
#
# Clasificación de las comprobaciones (decidida por los metatests):
# - B-25 es isostático: solo los desplazamientos, los giros y la energía son
#   verificación independiente; esfuerzos y reacciones salen de la estática.
#   El giro físico θ_x es el mismo número que φ (B-21): se contrasta como
#   verificación redundante, no como una VI más.
# - Metatests: E perturbado en el primer elemento (fallan todas las VI y VR
#   y nada más); la proyección del peso mutada (componentes intercambiadas),
#   el peso sin proyectar (qȳ = −q, como en un elemento horizontal) y el
#   espejo (qȳ con el signo cambiado).

using FIM
using LinearAlgebra: dot

const DATOS_B25 = (L = 2.8, alpha = deg2rad(25), E = 210e9, A = 4e-3, I = 2e-5, P = 1200.0,
                   rho = 7850.0, g = 9.81, n = 4)
const HIPOTESIS_B25 = ["pequeños desplazamientos", "material elástico lineal", "Euler–Bernoulli con axil",
                       "brazo recto de sección constante, empotrado en el eje de seguimiento y orientado alejándose de él (ADR-012 §4)",
                       "peso propio q = ρ g A uniforme por unidad de longitud del brazo",
                       "pesos verticales concentrados en la mitad y en la punta", "sin pandeo (axil pequeño)"]

"""
    resolver_b25(; L, alpha, E, A, I, P, rho, g, n, lado = :derecho, fE1 = 1.0, mutacion = :ninguna)

Brazo del plano y–z con peso propio q = ρ g A y pesos P en s = L/2 y s = L.
Geometría en coordenadas físicas, (y, z) = (s sen α, ∓s cos α) para el brazo
derecho (β = α) o izquierdo (β = π − α), pasada al sistema 2D con
`coordenadas_2d`. El peso propio se proyecta en cada elemento con
`gravedad_local` y entra en `cargas_nodales_equivalentes_viga2d` y en
`esfuerzos_viga2d`. Mutaciones (solo en los metatests): `:proyeccion`
intercambia las componentes, (qx, qy) = (−q cos β, −q sen β); `:espejo`
cambia el signo de qy, (−q sen β, +q cos β); `:sin_proyeccion` aplica el
peso como si el elemento fuera horizontal, (0, −q). `n` debe ser par.
"""
function resolver_b25(; L, alpha, E, A, I, P, rho, g, n, lado = :derecho, fE1 = 1.0, mutacion = :ninguna)
    iseven(n) || throw(ArgumentError("n = $n: debe ser par para que haya un nudo en la mitad del brazo (peso en L/2)"))
    lado in (:derecho, :izquierdo) || throw(ArgumentError("lado debe ser :derecho o :izquierdo"))
    mutacion in (:ninguna, :proyeccion, :espejo, :sin_proyeccion) || throw(ArgumentError("mutación desconocida: $mutacion"))
    function peso_local(ex, ey, q)
        qx, qy = gravedad_local(ex, ey; q = q)
        mutacion === :proyeccion && return (qy, qx)                       # error: componentes intercambiadas
        mutacion === :espejo && return (qx, -qy)                          # error: ȳ invertido
        mutacion === :sin_proyeccion && return (0.0, -q)                  # error: peso sin proyectar
        return (qx, qy)
    end
    #region b25
    q = rho * g * A                                                       # peso propio [N/m]
    sz = lado === :derecho ? -1.0 : 1.0
    s_ = collect(range(0.0, L; length = n + 1))
    fisicas = [(s * sin(alpha), sz * s * cos(alpha)) for s in s_]         # (y, z) de cada nudo
    coord = reduce(vcat, [collect(coordenadas_2d(y, z))' for (y, z) in fisicas])
    gdl = numerar_gdl(n + 1, 3)
    elementos = [(e, e + 1) for e in 1:n]
    Es = [e == 1 ? fE1 * E : E for e in 1:n]
    K = zeros(3(n + 1), 3(n + 1))
    f = zeros(3(n + 1))
    cargas_el = Tuple{Float64,Float64}[]
    for (e, el) in enumerate(elementos)
        ex, ey = coordenadas_elemento(coord, el)
        ge = gdl_elemento(gdl, el)
        ensamblar!(K, ge, rigidez_viga2d(ex, ey; E = Es[e], A = A, I = I))
        qx, qy = peso_local(ex, ey, q)
        push!(cargas_el, (qx, qy))
        f[ge] .+= cargas_nodales_equivalentes_viga2d(ex, ey; qx = qx, qy = qy)
    end
    cargados = [findfirst(≈(L / 2), s_), n + 1]                           # mitad y punta
    for k in cargados
        f[gdl[k, :]] .+= desplazamientos_2d(-P, 0.0, 0.0)                 # peso (0, −P, 0) en físicos
    end
    u, r = resolver(K, f, gdl[1, :]; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, el)..., u[gdl_elemento(gdl, el)];
                            E = Es[e], A = A, I = I, qx = cargas_el[e][1], qy = cargas_el[e][2])
           for (e, el) in enumerate(elementos)]
    fis = [desplazamientos_fisicos(u[gdl[k, :]]...) for k in 1:n+1]     # (u_y, u_z, θ_x)
    #endregion
    T = transformacion_viga2d(coord[1:2, 1], coord[1:2, 2])[1:3, 1:3]
    ul = reduce(hcat, [T * u[gdl[k, :]] for k in 1:n+1])'                 # (ū, v̄, φ) locales del brazo
    beta = lado === :derecho ? alpha : π - alpha
    return (; s = s_, coord, gdl, elementos, Es, K, f, u, r, esf, fis, ul, cargados, q, beta, cargas_el,
            prescritos = gdl[1, :], diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end

"""Referencia analítica de B-25 en los nudos de `sol`."""
# Solo datos (q = ρgA desde los datos, no desde el motor); del motor solo se
# toman el lado (β) y las abscisas de los nudos donde se evalúa.
ref_b25(sol; L, E, A, I, P, rho, g, kw...) =
    AnaliticaColector.b25(; L, beta = sol.beta, E, A, I, q = rho * g * A, cargas = [(L / 2, P), (L, P)], x = sol.s)

function tolerancias_b25(sol; L, E, I, A, P, kw...)
    F = abs(P) + sol.q * L                                                # carga característica
    return tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = F * L^3 / (E * I),
                                 giro = F * L^2 / (E * I), axil = F * L / (E * A),
                                 fuerza = F, momento = F * L, energia = F^2 * L^3 / (E * I))
end

function comprobar_b25(sol, ref; L, alpha, E, I, A, P, kw...)
    lado = sol.beta == alpha ? " (brazo derecho)" : " (brazo izquierdo)"
    t = tolerancias_b25(sol; L, E, I, A, P)
    rtol = t.rtol
    g = sol.gdl
    n = length(sol.esf)
    Ub = cota_bloque_u(sol)
    # Cotas de redondeo de V y M: parte de Hermite (cotas_esfuerzos_elemento)
    # más |solución particular| (sin cancelación propia).
    cot = map(enumerate(sol.elementos)) do (e, el)
        ch = cotas_esfuerzos_elemento(coordenadas_elemento(sol.coord, el)..., Ub[gdl_elemento(g, el)];
                                      E = sol.Es[e], I = I, xs = sol.esf[e].x)
        qy = abs(sol.cargas_el[e][2]); Le = sol.esf[e].x[end]
        (V = ch.V .+ qy * Le / 2, M = ch.M .+ qy * Le^2 / 12)
    end
    cota_r = abs.(sol.K) * Ub .+ abs.(sol.f)
    x0 = [sol.s[e] for e in 1:n]; x1 = [sol.s[e+1] for e in 1:n]          # extremos de cada elemento
    N0 = [s.N[1] for s in sol.esf]; N1 = [s.N[end] for s in sol.esf]
    V0 = [s.V[1] for s in sol.esf]; V1 = [s.V[end] for s in sol.esf]
    M0 = [s.M[1] for s in sol.esf]; M1 = [s.M[end] for s in sol.esf]
    cV0 = [c_.V[1] for c_ in cot]; cV1 = [c_.V[end] for c_ in cot]
    cM0 = [c_.M[1] for c_ in cot]; cM1 = [c_.M[end] for c_ in cot]
    # Salto exacto de energía: la solución particular de cada elemento es
    # ortogonal en energía a la aproximación (N2b). Se calcula SOLO con datos
    # de la referencia (q_t, q_a analíticas, E nominal y elementos de L/n):
    # nada del motor entra en el valor de referencia.
    salto = n * (ref.q_t^2 * (L / n)^5 / (1440 * E * I) + ref.q_a^2 * (L / n)^3 / (24 * E * A))
    U = dot(sol.f, sol.u) / 2
    c = NamedTuple[
        contraste("flechas normales nodales v̄ frente a la superposición de voladizos", VI, sol.ul[:, 2], ref.v;
                  atol = t.atol_desplazamiento, rtol),
        contraste("giros nodales frente a la superposición de voladizos", VI, sol.ul[:, 3], ref.phi;
                  atol = t.atol_giro, rtol),
        contraste("desplazamientos axiles nodales ū frente a la superposición", VI, sol.ul[:, 1], ref.u;
                  atol = t.atol_axil, rtol),
        contraste("desplazamientos físicos u_y de los nudos (B-21)", VI, [f_[1] for f_ in sol.fis], ref.u_y;
                  atol = t.atol_desplazamiento, rtol),
        contraste("desplazamientos físicos u_z de los nudos (B-21)", VI, [f_[2] for f_ in sol.fis], ref.u_z;
                  atol = t.atol_desplazamiento, rtol),
        contraste("giros físicos θ_x de los nudos (B-21; θ_x = φ: redundante)", VR, [f_[3] for f_ in sol.fis], ref.phi;
                  atol = t.atol_giro, rtol),
        contraste("energía: U − ½fᵀu = Σ [qȳ²L_e⁵/(1440EI) + qx̄²L_e³/(24EA)] (solución particular)", VI,
                  U, ref.U - salto; atol = t.atol_energia, rtol),
        contraste("N en los extremos de cada elemento (estática)", CI, vcat(N0, N1),
                  vcat(ref.N.(x0, :derecha), ref.N.(x1, :izquierda)); atol = t.atol_fuerza, rtol),
        contraste("V en los extremos de cada elemento (estática)", CI, vcat(V0, V1),
                  vcat(ref.V.(x0, :derecha), ref.V.(x1, :izquierda));
                  atol = rtol .* vcat(cV0, cV1) .+ t.atol_fuerza, rtol),
        contraste("M en los extremos de cada elemento (estática; signo según i→j)", CI, vcat(M0, M1),
                  vcat(ref.M.(x0, :derecha), ref.M.(x1, :izquierda));
                  atol = rtol .* vcat(cM0, cM1) .+ t.atol_momento, rtol),
        contraste("M en el empotramiento = −cos β·[qL²/2 + ΣP a] (estática)", CI, M0[1], ref.M_empotramiento;
                  atol = rtol * cM0[1] + t.atol_momento, rtol),
        contraste("reacciones del empotramiento (R_X, R_Y, M) (estática)", CI, sol.r[g[1, :]], [ref.R.X, ref.R.Y, ref.R.M];
                  atol = rtol .* cota_r[g[1, :]] .+ t.atol_fuerza .* [1, 1, L], rtol),
        contraste("dM/dx̄ = −V en el centro de cada elemento (M cuadrático, V lineal)", CI,
                  (M1 .- M0) ./ (x1 .- x0), -(V0 .+ V1) ./ 2;
                  atol = rtol .* ((cM0 .+ cM1) ./ (x1 .- x0) .+ cV0 .+ cV1) .+ t.atol_fuerza, rtol),
        contraste("dV/dx̄ = −qȳ en cada elemento (solución particular)", CI,
                  (V1 .- V0) ./ (x1 .- x0), [-q[2] for q in sol.cargas_el];
                  atol = rtol .* (cV0 .+ cV1) ./ (x1 .- x0) .+ t.atol_fuerza / L, rtol),
        contraste("M = 0 en la punta (extremo libre)", "contorno", M1[n], 0.0;
                  atol = rtol * cM1[n] + t.atol_momento, rtol = 0.0),
        contraste("V y N junto a la punta = componentes del peso de la punta (contorno natural)", "contorno",
                  [V1[n], N1[n]], [ref.V(L, :izquierda), ref.N(L, :izquierda)];
                  atol = rtol * cV1[n] + t.atol_fuerza, rtol),
        booleana("brazo comprimido (N < 0) por los pesos", "signos", all(<(0), vcat(N0, N1))),
        booleana("la punta baja (u_y < 0)", "signos", sol.fis[end][1] < 0)]
    # Fibra traccionada en el empotramiento, en globales: −signo(M)·ȳ debe ser
    # la fibra superior del brazo (la que mira hacia arriba, Y > 0).
    yb = [-sin(sol.beta), cos(sol.beta)]
    push!(c, booleana("fibra traccionada en el empotramiento: la superior del brazo", "signos",
                      (-sign(M0[1]) .* yb)[2] > 0))
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord, gdl_phi = g[:, 3]))
    return [merge(x, (nombre = x.nombre * lado,)) for x in c]
end
