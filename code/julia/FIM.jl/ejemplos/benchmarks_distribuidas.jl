# Benchmarks con cargas distribuidas B-05, B-09, B-10, B-11 y B-12 resueltos
# con FIM.jl (cargas nodales equivalentes y esfuerzos con carga en el vano),
# y su contraste con la referencia analítica, que se recibe como dato.
#
# Requiere haber incluido antes ejemplos/benchmarks_basicos.jl (funciones
# `contraste`, `booleana`, `tolerancias_benchmark`, `comprobaciones_comunes`
# y las constantes de categoría VI, VR y CI). Lo usan
# test/test_benchmarks_distribuidas.jl y los generadores
# code/julia/referencia/generar_b{05,09,10,11,12}.jl.
#
# Sistema computacional 2D (ADR-012), unidades SI; carga uniforme w > 0
# hacia abajo (qȳ = −w en los elementos horizontales). Datos sintéticos de
# prueba (clase SIN, ADR-007).
#
# Clasificación (revisión de N2a, R1; revisión de N2b, I-1, I-2 y m-8):
# - isostáticas (B-05, B-09, B-10): son verificación independiente los
#   desplazamientos y la energía; los esfuerzos y las reacciones los da la
#   estática (consistencia interna). Los M y V interiores contrastan además
#   la coherencia entre las cargas nodales equivalentes y la solución
#   particular, y fallan si se altera una de las dos;
# - hiperestáticas (B-11, B-12): las reacciones y los esfuerzos dependen de
#   la compatibilidad (son homogéneos de grado 0 en la rigidez y verifican
#   su reparto) y también son verificación independiente.
# - Energía: con cargas consistentes, el error del modelo en cada elemento
#   es la solución particular del biempotrado, ortogonal en energía a la
#   aproximación; por eso U − U_h es exactamente Σ q²L_e⁵/(1440 E I) en las
#   vigas y Σ q²L_e³/(24 E A) en las barras, con U_h = ½fᵀu.
# - Metatests: (1) E perturbado solo en el PRIMER elemento (en una
#   hiperestática, un E uniforme no cambia las reacciones); (2) mutaciones
#   de lo que añade N2b: cargas nodales equivalentes sin momentos o con el
#   signo cambiado, y solución particular de M y V con el signo cambiado.

using FIM
using LinearAlgebra: dot

"""
    cota_bloque_u(sol) -> Vector{Float64}

Escala de error de cada desplazamiento coherente con la cota en norma de
`rtol_resolucion` (en las variables escaladas ũ_j = u_j √K_jj): para los
gdl libres, U_j = max(|u_j|, ‖ũ‖∞/√K_jj); para los prescritos, |u_j| (= 0).
Multiplicada por rtol acota el error de u_j; propagada con |coeficientes|
acota el de M, V y las reacciones (I-4 de la revisión de N2b).
"""
function cota_bloque_u(sol)
    libres = sol.diagnostico.libres
    d = [sol.K[j, j] for j in libres]
    s = maximum(abs.(sol.u[libres]) .* sqrt.(d))
    U = abs.(sol.u)
    U[libres] = max.(abs.(sol.u[libres]), s ./ sqrt.(d))
    return U
end

# ---------------------------------------------------------------------------
# B-05 · Barra con carga axial uniforme (elementos lineales)
# ---------------------------------------------------------------------------

const DATOS_B05 = (L = 2.0, E = 210e9, A = 3e-4, q = 5.0e3, n = 4)   # m, Pa, m², N/m, elementos
const HIPOTESIS_B05 = ["pequeños desplazamientos", "material elástico lineal", "barra articulada, solo axil",
                       "sección constante", "carga axial uniforme de tracción"]

function resolver_b05(; L, E, A, q, n, fE1 = 1.0)
    #region b05
    x = collect(range(0.0, L; length = n + 1))
    coord = [x zeros(n + 1)]
    gdl = numerar_gdl(n + 1, 2)              # (u_X, u_Y) por nudo
    K = zeros(2(n + 1), 2(n + 1)); f = zeros(2(n + 1))
    for e in 1:n
        ex, ey = coordenadas_elemento(coord, (e, e + 1))
        Ee = e == 1 ? fE1 * E : E            # fE1 ≠ 1 solo en el metatest
        ensamblar!(K, f, gdl_elemento(gdl, (e, e + 1)), rigidez_barra2d(ex, ey; E = Ee, A = A),
                   cargas_nodales_equivalentes_barra2d(ex, ey; qx = q))
    end
    # Nudo 1 fijo; u_Y de todos los nudos impedido (la barra no tiene
    # rigidez transversal).
    prescritos = sort(vcat(gdl[1, 1], gdl[:, 2]))
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    N = [esfuerzos_barra2d(coordenadas_elemento(coord, (e, e + 1))..., u[gdl_elemento(gdl, (e, e + 1))];
                           E = (e == 1 ? fE1 * E : E), A = A, qx = q, n = 2).N for e in 1:n]
    #endregion
    return (; x, coord, gdl, K, f, u, r, N, prescritos, diagnostico = diagnosticar_rigidez(K, prescritos))
end

"""
    amplificacion_bloque_barra(sol; E, A, q) -> Float64

Amplificación por bloques del redondeo de N recuperado en B-05:
max(Σ|términos|)/max|N|, con N = (EA/L)(u_j − u_i) + q(L/2 − x̄) (m-7).
"""
function amplificacion_bloque_barra(sol; E, A, q)
    cotas = Float64[]
    for e in eachindex(sol.N)
        L = sol.x[e+1] - sol.x[e]
        ui, uj = sol.u[sol.gdl[e, 1]], sol.u[sol.gdl[e+1, 1]]
        push!(cotas, E * A / L * (abs(ui) + abs(uj)) + abs(q) * L / 2)
    end
    return max(maximum(cotas) / maximum(abs, reduce(vcat, sol.N)), 1.0)
end

tolerancias_b05(sol; L, E, A, q, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(q) * L^2 / (E * A),
                          fuerza = abs(q) * L, energia = q^2 * L^3 / (E * A))

function comprobar_b05(sol, ref; L, E, A, q, kw...)
    t = tolerancias_b05(sol; L, E, A, q)
    rtol = t.rtol
    g = sol.gdl
    n = length(sol.N)
    Ni = [Ne[1] for Ne in sol.N]; Nj = [Ne[2] for Ne in sol.N]
    U = dot(sol.f, sol.u) / 2
    c = NamedTuple[contraste("desplazamientos nodales frente a q(Lx − x²/2)/(EA)", VI, sol.u[g[:, 1]], ref.u;
                   atol = t.atol_desplazamiento, rtol),
         contraste("N en el extremo i de cada elemento frente a q(L − x) (estática)", CI, Ni, ref.N[1:n];
                   atol = t.atol_fuerza, rtol),
         contraste("N en el extremo j de cada elemento frente a q(L − x) (estática)", CI, Nj, ref.N[2:n+1];
                   atol = t.atol_fuerza, rtol),
         contraste("reacción en el empotramiento = −qL (estática)", CI, sol.r[g[1, 1]], ref.R;
                   atol = t.atol_fuerza, rtol),
         contraste("energía: U − ½fᵀu = Σ q²L_e³/(24EA) (error de la solución particular)", VI,
                   U, ref.U - sum(q^2 * (sol.x[e+1] - sol.x[e])^3 / (24 * E * A) for e in 1:n);
                   atol = t.atol_energia, rtol),
         booleana("barra traccionada (N > 0) con q > 0", "signos", all(>(0), Ni)),
         contraste("N = 0 en el extremo libre", "contorno", Nj[end], 0.0; atol = t.atol_fuerza, rtol = 0.0)]
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord))
    return c
end

# ---------------------------------------------------------------------------
# Vigas horizontales con carga uniforme (B-09 a B-12)
# ---------------------------------------------------------------------------

"""
    resolver_viga_uniforme(; tramos, n, E, A, I, w, apoyos, fE1 = 1.0)

Viga horizontal continua de vanos `tramos` (longitudes, m), con `n`
elementos por vano y carga uniforme w hacia abajo. `apoyos` es un vector de
pares `x => tipo`, con tipo `:empotramiento` (u_X, u_Y, φ), `:articulacion`
(u_X, u_Y) o `:deslizadera` (u_Y). `fE1` multiplica E solo en el primer
elemento (metatest). Los esfuerzos se calculan en los extremos y el centro
de cada elemento.
"""
function resolver_viga_uniforme(; tramos, n, E, A, I, w, apoyos, fE1 = 1.0, mutacion = :ninguna)
    mutacion in (:ninguna, :fe_sin_momentos, :fe_momentos_signo, :Mp_signo) ||
        throw(ArgumentError("mutación desconocida: $mutacion"))
    #region viga_uniforme
    x = [0.0]
    for Lt in tramos, _ in 1:n
        push!(x, x[end] + Lt / n)
    end
    nn = length(x)
    coord = [x zeros(nn)]
    gdl = numerar_gdl(nn, 3)
    K = zeros(3nn, 3nn); f = zeros(3nn)
    Es = [e == 1 ? fE1 * E : E for e in 1:nn-1]
    for e in 1:nn-1
        ex, ey = coordenadas_elemento(coord, (e, e + 1))
        fe = cargas_nodales_equivalentes_viga2d(ex, ey; qy = -w)        # carga hacia abajo
        mutacion === :fe_sin_momentos && (fe[[3, 6]] .= 0.0)            # solo en el metatest
        mutacion === :fe_momentos_signo && (fe[[3, 6]] .*= -1)
        ensamblar!(K, f, gdl_elemento(gdl, (e, e + 1)), rigidez_viga2d(ex, ey; E = Es[e], A = A, I = I), fe)
    end
    componentes = Dict(:empotramiento => 1:3, :articulacion => 1:2, :deslizadera => 2:2)
    prescritos = Int[]
    for (xa, tipo) in apoyos
        nudo = findfirst(ξ -> isapprox(ξ, xa; atol = 1e-12 * x[end]), x)
        append!(prescritos, gdl[nudo, componentes[tipo]])
    end
    sort!(prescritos)
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, (e, e + 1))..., u[gdl_elemento(gdl, (e, e + 1))];
                            E = Es[e], A = A, I = I, qy = -w, n = 3) for e in 1:nn-1]
    #endregion
    if mutacion === :Mp_signo                # solo en el metatest: −(solución particular)
        esf = map(enumerate(esf)) do (e, s)
            L = x[e+1] - x[e]; q = -w
            Vp = q .* (L / 2 .- s.x); Mp = q .* (6 .* s.x .^ 2 .- 6L .* s.x .+ L^2) ./ 12
            (x = s.x, N = s.N, V = s.V .- 2Vp, M = s.M .- 2Mp)
        end
    end
    return (; x, coord, gdl, K, f, u, r, esf, Es, prescritos, w,
            diagnostico = diagnosticar_rigidez(K, prescritos))
end

"""
    cotas_esfuerzos_viga(sol, e; I) -> (V, M)

Cota, punto a punto, del redondeo de V y M recuperados en el elemento `e`:
Σ|coeficientes|·U_j de la expresión de Hermite, con U_j la escala de error
de cada desplazamiento coherente con la cota en norma (`cota_bloque_u`),
más |solución particular|. Se usa como escala del atol (rtol × cota):
cubre la cancelación sin un factor global (R3 de N2a; I-4 de N2b).
"""
function cotas_esfuerzos_viga(sol, e; I, Ub = cota_bloque_u(sol))
    ue = Ub[gdl_elemento(sol.gdl, (e, e + 1))]
    L = sol.x[e+1] - sol.x[e]
    EI = sol.Es[e] * I
    v1, φ1, v2, φ2 = ue[2], ue[3], ue[5], ue[6]          # elementos horizontales: locales = globales
    xs = sol.esf[e].x
    q = sol.w
    M = [EI / L^2 * (abs((-6 + 12ξ / L) * v1) + abs(L * (-4 + 6ξ / L) * φ1) + abs((6 - 12ξ / L) * v2) +
                     abs(L * (-2 + 6ξ / L) * φ2)) + abs(q) * (6ξ^2 + 6L * ξ + L^2) / 12 for ξ in xs]
    V = [EI / L^3 * (12abs(v1) + 6L * abs(φ1) + 12abs(v2) + 6L * abs(φ2)) + abs(q) * (L / 2 + ξ) for ξ in xs]
    return (; V, M)
end

const DATOS_VIGA = (E = 210e9, A = 2e-3, I = 4e-6, w = 1.0e4, n = 4)   # Pa, m², m⁴, N/m, elementos por vano
const DATOS_B09 = merge(DATOS_VIGA, (L = 2.0,))
const DATOS_B10 = merge(DATOS_VIGA, (L = 2.0,))
const DATOS_B11 = merge(DATOS_VIGA, (L = 2.0,))
const DATOS_B12 = merge(DATOS_VIGA, (L = 2.0,))
const HIPOTESIS_VIGA = ["pequeños desplazamientos", "material elástico lineal",
                        "Euler–Bernoulli (sin deformación por cortante)", "sección constante",
                        "carga uniforme w hacia abajo en ejes locales (qȳ = −w)", "sin carga axial"]

resolver_b09(; L, n, E, A, I, w, fE1 = 1.0, mutacion = :ninguna) =
    resolver_viga_uniforme(; tramos = [L], n, E, A, I, w, apoyos = [0.0 => :empotramiento], fE1, mutacion)
resolver_b10(; L, n, E, A, I, w, fE1 = 1.0, mutacion = :ninguna) =
    resolver_viga_uniforme(; tramos = [L], n, E, A, I, w, apoyos = [0.0 => :articulacion, L => :deslizadera], fE1, mutacion)
resolver_b11(; L, n, E, A, I, w, fE1 = 1.0, mutacion = :ninguna) =
    resolver_viga_uniforme(; tramos = [L], n, E, A, I, w, apoyos = [0.0 => :empotramiento, L => :deslizadera], fE1, mutacion)
resolver_b12(; L, n, E, A, I, w, fE1 = 1.0, mutacion = :ninguna) =
    resolver_viga_uniforme(; tramos = [L, L], n, E, A, I, w,
                           apoyos = [0.0 => :articulacion, L => :deslizadera, 2L => :deslizadera], fE1, mutacion)

tolerancias_viga(sol; L, E, I, w, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(w) * L^4 / (E * I),
                          giro = abs(w) * L^3 / (E * I), fuerza = abs(w) * L, momento = abs(w) * L^2,
                          energia = w^2 * L^5 / (E * I))

"""
    comprobar_viga(sol, ref; hiperestatica, reacciones, nulos_M, signos, L, E, I, w)

Contrastes comunes de las vigas con carga uniforme:

- `reacciones`: vector de pares (gdl, valor analítico) de las reacciones
  que se comparan;
- `nulos_M`: abscisas donde M = 0 por el contorno (extremos articulados o
  libres);
- `signos`: vector de (nombre, condición) ya evaluadas.
"""
function comprobar_viga(sol, ref; hiperestatica::Bool, reacciones, nulos_M, signos, L, E, I, w, kw...)
    t = tolerancias_viga(sol; L, E, I, w)
    rtol = t.rtol
    g = sol.gdl
    ne = length(sol.esf)
    cat_esf = hiperestatica ? VI : CI
    sufijo = hiperestatica ? "" : " (estática)"
    xs = reduce(vcat, [s.x .+ sol.x[e] for (e, s) in enumerate(sol.esf)])
    medios = reduce(vcat, [fill(sol.x[e] + s.x[end] / 2, length(s.x)) for (e, s) in enumerate(sol.esf)])
    Ms = reduce(vcat, [s.M for s in sol.esf]); Vs = reduce(vcat, [s.V for s in sol.esf])
    Ub = cota_bloque_u(sol)
    cotas = [cotas_esfuerzos_viga(sol, e; I, Ub) for e in 1:ne]
    cota_r = abs.(sol.K) * Ub .+ abs.(sol.f)
    cM = reduce(vcat, [cc.M for cc in cotas]); cV = reduce(vcat, [cc.V for cc in cotas])
    U = dot(sol.f, sol.u) / 2
    c = NamedTuple[contraste("flechas nodales frente a la analítica", VI, sol.u[g[:, 2]], ref.v;
                   atol = t.atol_desplazamiento, rtol),
         contraste("giros nodales frente a la analítica", VI, sol.u[g[:, 3]], ref.phi;
                   atol = t.atol_giro, rtol),
         contraste("M en extremos y centro de los elementos frente a la analítica" * sufijo, cat_esf, Ms, ref.M_en(xs, medios);
                   atol = rtol .* cM .+ t.atol_momento, rtol),
         contraste("V en extremos y centro de los elementos frente a la analítica" * sufijo, cat_esf, Vs, ref.V_en(xs, medios);
                   atol = rtol .* cV .+ t.atol_fuerza, rtol)]
    for (nombre, gd, val) in reacciones
        push!(c, contraste(nombre * sufijo, cat_esf, sol.r[gd], val; atol = rtol * cota_r[gd], rtol))
    end
    push!(c, contraste("u_X = 0 en todos los nudos (sin carga axial)", CI, sol.u[g[:, 1]], zeros(size(g, 1));
                       atol = t.atol_desplazamiento, rtol = 0.0))
    salto = sum(w^2 * (sol.x[e+1] - sol.x[e])^5 / (1440 * E * I) for e in 1:ne)
    push!(c, contraste("energía: U − ½fᵀu = Σ w²L_e⁵/(1440EI) (error de la solución particular)", VI,
                       U, ref.U - salto; atol = t.atol_energia, rtol))
    for xa in nulos_M
        k = argmin(abs.(xs .- xa))
        push!(c, contraste("M = 0 en x = $(xa) m (extremo articulado o libre)", "contorno", Ms[k], 0.0;
                           atol = rtol * cM[k] + t.atol_momento, rtol = 0.0))
    end
    for (nombre, cumple) in signos
        push!(c, booleana(nombre, "signos", cumple))
    end
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord, gdl_phi = g[:, 3]))
    return c
end

# Referencia analítica evaluada en los nudos y con funciones M(x), V(x) para
# los puntos de cálculo de los esfuerzos.
# Si la analítica admite `tramo` (B-12), cada punto se asigna al vano de su
# elemento (V salta en los apoyos intermedios).
function referencia_viga(f, sol; L, E, I, w, kw...)
    r = f(; L, E, I, w, x = sol.x)
    con_tramo = hasmethod(f, Tuple{}, (:L, :E, :I, :w, :x, :tramo))
    function en(xs, medios, campo)
        con_tramo || return getfield(f(; L, E, I, w, x = xs), campo)
        return getfield(f(; L, E, I, w, x = xs, tramo = [m <= L ? 1 : 2 for m in medios]), campo)
    end
    return merge(r, (M_en = (xs, medios) -> en(xs, medios, :M), V_en = (xs, medios) -> en(xs, medios, :V)))
end

function comprobar_b09(sol, ref; L, E, I, w, kw...)
    g = sol.gdl
    return comprobar_viga(sol, ref; hiperestatica = false, L, E, I, w,
        reacciones = [("reacción vertical wL", g[1, 2], ref.R.Y),
                      ("momento de reacción wL²/2 antihorario", g[1, 3], ref.R.M)],
        nulos_M = [L],
        signos = [("M < 0 en el empotramiento (tracciona la fibra superior)", sol.esf[1].M[1] < 0),
                  ("el extremo baja y gira en sentido horario", sol.u[g[end, 2]] < 0 && sol.u[g[end, 3]] < 0)])
end

function comprobar_b10(sol, ref; L, E, I, w, kw...)
    g = sol.gdl
    # Punto de cálculo de esfuerzos más cercano a L/2 (extremo o centro de un elemento).
    puntos = [(e, k) for e in eachindex(sol.esf) for k in eachindex(sol.esf[e].x)]
    e, k = puntos[argmin([abs(sol.x[e] + sol.esf[e].x[k] - L / 2) for (e, k) in puntos])]
    return comprobar_viga(sol, ref; hiperestatica = false, L, E, I, w,
        reacciones = [("reacción en A = wL/2", g[1, 2], ref.R.A), ("reacción en B = wL/2", g[end, 2], ref.R.B)],
        nulos_M = [0.0, L],
        signos = [("M > 0 en el centro del vano (tracciona la fibra inferior)", sol.esf[e].M[k] > 0),
                  ("la viga baja en todos los nudos interiores", all(<(0), sol.u[g[2:end-1, 2]]))])
end

function comprobar_b11(sol, ref; L, E, I, w, kw...)
    g = sol.gdl
    return comprobar_viga(sol, ref; hiperestatica = true, L, E, I, w,
        reacciones = [("reacción en el empotramiento = 5wL/8", g[1, 2], ref.R.A),
                      ("momento de empotramiento wL²/8 antihorario", g[1, 3], ref.R.M_A),
                      ("reacción en el apoyo = 3wL/8", g[end, 2], ref.R.B)],
        nulos_M = [L],
        signos = [("M < 0 en el empotramiento", sol.esf[1].M[1] < 0)])
end

function comprobar_b12(sol, ref; L, E, I, w, kw...)
    g = sol.gdl
    central = findfirst(ξ -> isapprox(ξ, L; atol = 1e-12 * L), sol.x)
    return comprobar_viga(sol, ref; hiperestatica = true, L, E, I, w,
        reacciones = [("reacción en el apoyo izquierdo = 3wL/8", g[1, 2], ref.R.A),
                      ("reacción en el apoyo central = 5wL/4", g[central, 2], ref.R.B),
                      ("reacción en el apoyo derecho = 3wL/8", g[end, 2], ref.R.C)],
        nulos_M = [0.0, 2L],
        signos = [("M < 0 en el apoyo central (tracciona la fibra superior)", sol.esf[central].M[1] < 0)])
end

# ---------------------------------------------------------------------------
# Escritura de las referencias JSON (la usan los generadores)
# ---------------------------------------------------------------------------

"""
    amplificacion_bloque_viga(sol; I) -> Float64

Amplificación del redondeo de M y V recuperados, por bloques (como compara
la CI, en norma infinito): max(cota)/max|valor| para M y para V. Multiplica
el κ declarado para la reproducibilidad.
"""
function amplificacion_bloque_viga(sol; I)
    cotas = [cotas_esfuerzos_viga(sol, e; I) for e in eachindex(sol.esf)]
    Ms = reduce(vcat, [s.M for s in sol.esf]); Vs = reduce(vcat, [s.V for s in sol.esf])
    aM = maximum(reduce(vcat, [c.M for c in cotas])) / maximum(abs, Ms)
    aV = maximum(reduce(vcat, [c.V for c in cotas])) / maximum(abs, Vs)
    return max(aM, aV, 1.0)
end

"""
    escribir_viga_uniforme(id, titulo, resolver, comprobar, analitica, datos;
                           apoyos, generador, raiz, fecha)

Resuelve, comprueba y escribe `data/referencia/<id>.json` de una viga con
carga uniforme (B-09 a B-12).
"""
function escribir_viga_uniforme(id, titulo, res, comp, f, d; apoyos, generador, raiz, fecha)
    s = res(; d...)
    ref = referencia_viga(f, s; d...)
    c = comp(s, ref; d...)
    g = s.gdl
    xs = reduce(vcat, [e.x .+ s.x[k] for (k, e) in enumerate(s.esf)])
    am = amplificacion_bloque_viga(s; I = d.I)
    t = merge(tolerancias_viga(s; d...), (amplificacion_esfuerzos = am,))
    medios = reduce(vcat, [fill(s.x[k] + e.x[end] / 2, length(e.x)) for (k, e) in enumerate(s.esf)])
    salto = sum(d.w^2 * (s.x[k+1] - s.x[k])^5 / (1440 * d.E * d.I) for k in eachindex(s.esf))
    analitica = (x = s.x, v = ref.v, phi = ref.phi, x_esfuerzos = xs,
                 M = ref.M_en(xs, medios), V = ref.V_en(xs, medios),
                 R = ref.R, U = ref.U, U_h = ref.U - salto)
    return escribir_benchmark(id, titulo;
        hipotesis = HIPOTESIS_VIGA,
        modelo = (sistema = "computacional 2D (ADR-012)",
                  elementos = "$(d.n) elementos viga-pórtico por vano (rigidez_viga2d), carga con cargas_nodales_equivalentes_viga2d",
                  apoyos = apoyos, carga = "w hacia abajo en toda la viga (qȳ = −w)"),
        datos = d,
        unidades = (E = "Pa", A = "m²", I = "m⁴", w = "N/m", n = "elementos por vano", L = "m",
                    x = "m", v = "m", phi = "rad", x_esfuerzos = "m", M = "N·m", V = "N",
                    R = "N (reacciones verticales); N·m (momentos)", U = "J", U_h = "J",
                    reacciones_Y = "N", reacciones_M = "N·m", amplificacion_esfuerzos = "1"),
        analitica = analitica,
        # u_X es nulo en teoría (sin carga axial): no se guarda.
        matricial = (x = s.x, v = s.u[g[:, 2]], phi = s.u[g[:, 3]], x_esfuerzos = xs,
                     M = reduce(vcat, [e.M for e in s.esf]), V = reduce(vcat, [e.V for e in s.esf]),
                     reacciones_Y = [s.r[p] for p in s.prescritos if p % 3 == 2],
                     reacciones_M = [s.r[p] for p in s.prescritos if p % 3 == 0],
                     U_h = dot(s.f, s.u) / 2),
        comprobaciones = c, tolerancias = t,
        condicion = s.diagnostico.condicion * am,
        generador = generador, raiz = raiz, fecha = fecha,
        entradas = ["benchmarks_distribuidas.jl"])
end

# ---------------------------------------------------------------------------
# Voladizo inclinado con carga repartida (I-3 de la revisión de N2b): el caso
# de los brazos del colector
# ---------------------------------------------------------------------------

"""
    resolver_voladizo_inclinado(; L, n, E, A, I, beta, qx, qy)

Voladizo de longitud L empotrado en el origen y orientado un ángulo `beta`
respecto de X₂D (el eje local x̄ se aleja del empotramiento, ADR-012 §4),
con cargas uniformes `qx` y `qy` [N/m] en ejes locales. Devuelve además los
desplazamientos nodales en ejes locales (ū = T u) para contrastarlos con
las soluciones de la barra (B-05) y del voladizo (B-09), que no dependen
de β.
"""
function resolver_voladizo_inclinado(; L, n, E, A, I, beta, qx, qy)
    #region voladizo_inclinado
    s_ = collect(range(0.0, L; length = n + 1))
    coord = [s_ .* cos(beta) s_ .* sin(beta)]
    gdl = numerar_gdl(n + 1, 3)
    K = zeros(3(n + 1), 3(n + 1)); f = zeros(3(n + 1))
    for e in 1:n
        ex, ey = coordenadas_elemento(coord, (e, e + 1))
        ensamblar!(K, f, gdl_elemento(gdl, (e, e + 1)), rigidez_viga2d(ex, ey; E = E, A = A, I = I),
                   cargas_nodales_equivalentes_viga2d(ex, ey; qx = qx, qy = qy))
    end
    u, r = resolver(K, f, gdl[1, :]; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, (e, e + 1))..., u[gdl_elemento(gdl, (e, e + 1))];
                            E = E, A = A, I = I, qx = qx, qy = qy, n = 3) for e in 1:n]
    #endregion
    T = transformacion_viga2d(coord[1:2, 1], coord[1:2, 2])[1:3, 1:3]   # misma orientación en todos
    ul = reduce(hcat, [T * u[gdl[k, :]] for k in 1:n+1])'                # filas: (ū, v̄, φ) por nudo
    return (; x = s_, coord, gdl, K, f, u, r, esf, ul, prescritos = gdl[1, :],
            diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end
