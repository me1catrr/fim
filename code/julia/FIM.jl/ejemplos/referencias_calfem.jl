# B-07 y B-24: FIM.jl frente a una implementación EXTERNA (CALFEM).
#
# Las referencias son data/externos/calfem/b07.json (exs_bar2 y exs_beam2) y
# b24.json (brazo de ADR-012 §4, conectividad directa e invertida),
# generadas con calfem-python v3.6.16 (commit dc7d250, MIT, Copyright (c)
# 2018-2026 Division of Structural Mechanics) por la coordinadora (PR #26).
# CALFEM no es dependencia de FIM (ADR-001): aquí solo se leen sus salidas
# con `leer_referencia`. Mismo convenio de N, V y M (ADR-010): sin
# conversión.
#
# El modelo de FIM se construye desde el bloque `modelo` de cada caso: los
# mismos nudos, ex/ey (en exs_beam2 los pilares van de la cabeza a la base),
# edof (numeración de CALFEM sin columna de número, base 1, igual que
# numerar_gdl), cargas nodales, cargas repartidas en ejes locales y apoyos.
#
# Tolerancias (contraste entre dos implementaciones):
# - las dos resoluciones son estables hacia atrás: FIM, Cholesky con el
#   análisis escalado (error ≲ κ̃·eps); CALFEM, LU de numpy sobre K_LL sin
#   escalar (error ≲ κ₂(K_LL)·eps); además, sus matrices elementales difieren
#   en el redondeo de su construcción (≈ eps relativo). Diferencia entre
#   ambas ≤ 2·(10κ + 50)·eps, con κ = max(κ̃, κ₂(K_LL)): rtol_externo;
# - por bloques en norma infinito (traslaciones, giros, reacciones, N, V,
#   M), como en la CI; N, V y M con la amplificación de su recuperación
#   (cotas de Hermite y de la solución particular, por bloques);
# - residuos (r en los gdl libres y reacciones nulas en teoría, como R_X del
#   brazo con solo pesos verticales): SOLO cota absoluta de residuo, nunca
#   relativa: 10·n·eps·max(|K||u| + |f|) para los dos.
#
# Clasificación (criterio de N2: lo decide el metatest): en los casos
# hiperestáticos (exs_bar2, exs_beam2) desplazamientos, reacciones y
# esfuerzos son verificación independiente frente a la implementación
# externa; en el brazo isostático (B-24), solo los desplazamientos (los
# esfuerzos y reacciones salen de la estática). Requiere haber incluido
# ejemplos/benchmarks_basicos.jl, benchmarks_distribuidas.jl y
# benchmarks_porticos.jl.

using FIM
using LinearAlgebra: cond, Symmetric

const VE = "verificacion_independiente"     # (externa, CALFEM)
const RESIDUO = "residuo"

"""
    resolver_caso_calfem(caso; fE1 = 1.0, mutacion = :ninguna) -> NamedTuple

Resuelve con FIM.jl el modelo de un caso de las referencias de CALFEM.
`fE1` multiplica E del primer elemento; `mutacion = :fe_momentos_signo`
cambia el signo de los momentos de las cargas nodales equivalentes (solo en
los metatests).
"""
function resolver_caso_calfem(caso; fE1 = 1.0, mutacion = :ninguna)
    mutacion in (:ninguna, :fe_momentos_signo) || throw(ArgumentError("mutación desconocida: $mutacion"))
    m = caso["modelo"]
    gpn = m["gdl_por_nudo"]
    datos = get(m, "datos", Dict{String,Any}())
    nn = haskey(m, "nudos") ? length(m["nudos"]) : length(m["nudos_2d"])
    ndof = gpn * nn
    #region calfem_modelo
    K = zeros(ndof, ndof)
    f = Float64.(m["cargas_nodales"])
    props = NamedTuple[]
    for (k, el) in enumerate(m["elementos"])
        g = Int.(el["edof"])
        ex, ey = Float64.(el["ex"]), Float64.(el["ey"])
        E = Float64(get(el, "E", get(datos, "E", NaN))) * (k == 1 ? fE1 : 1.0)
        A = Float64(get(el, "A", get(datos, "A", NaN)))
        if gpn == 2
            ensamblar!(K, g, rigidez_barra2d(ex, ey; E = E, A = A))
            push!(props, (; g, ex, ey, E, A, I = NaN, qx = 0.0, qy = 0.0))
        else
            I = Float64(get(el, "I", get(datos, "I", NaN)))
            q = get(el, "eq_local", Dict("qx" => 0.0, "qy" => 0.0))
            qx, qy = Float64(q["qx"]), Float64(q["qy"])
            fe = cargas_nodales_equivalentes_viga2d(ex, ey; qx = qx, qy = qy)
            mutacion === :fe_momentos_signo && (fe[[3, 6]] .*= -1)       # solo en el metatest
            ensamblar!(K, f, g, rigidez_viga2d(ex, ey; E = E, A = A, I = I), fe)
            push!(props, (; g, ex, ey, E, A, I, qx, qy))
        end
    end
    prescritos = Int.(m["gdl_prescritos"])
    u, r = resolver(K, f, prescritos, Float64.(m["valores_prescritos"]))
    #endregion
    # Esfuerzos en los mismos puntos que la referencia (n equidistantes).
    esf = map(enumerate(props)) do (k, p)
        npt = length(caso["resultados"]["esfuerzos"][k]["x"])
        if gpn == 2
            (x = collect(range(0, geometria_barra2d(p.ex, p.ey)[1]; length = npt)),
             N = fill(esfuerzos_barra2d(p.ex, p.ey, u[p.g]; E = p.E, A = p.A), npt))
        else
            esfuerzos_viga2d(p.ex, p.ey, u[p.g]; E = p.E, A = p.A, I = p.I, qx = p.qx, qy = p.qy, n = npt)
        end
    end
    return (; K, f, u, r, esf, props, prescritos, gpn,
            diagnostico = diagnosticar_rigidez(K, prescritos))
end

"""
    rtol_externo(sol) -> (rtol, κ)

Tolerancia relativa del contraste con CALFEM: 2·rtol_resolucion(κ) con
κ = max(κ̃ escalado de FIM, κ₂ de K_LL sin escalar, que es el que gobierna
la resolución LU de CALFEM).
"""
function rtol_externo(sol)
    libres = sol.diagnostico.libres
    κ = max(sol.diagnostico.condicion, cond(Symmetric(sol.K[libres, libres])))
    return (2 * rtol_resolucion(κ), κ)
end

# Cota de redondeo, punto a punto, de N, V y M recuperados en un elemento
# (escala de error de u coherente con la cota en norma, más la solución
# particular de la carga repartida).
function cotas_esfuerzos_calfem(sol, k, Ub)
    p = sol.props[k]
    xs = sol.esf[k].x
    L = geometria_barra2d(p.ex, p.ey)[1]
    if sol.gpn == 2
        Ul = abs.(transformacion_barra2d(p.ex, p.ey)) * Ub[p.g]
        return (N = fill(p.E * p.A / L * (Ul[1] + Ul[3]), length(xs)),)
    end
    c = cotas_esfuerzos_elemento(p.ex, p.ey, Ub[p.g]; E = p.E, I = p.I, xs = xs)
    Ul = abs.(transformacion_viga2d(p.ex, p.ey)) * Ub[p.g]
    N = fill(p.E * p.A / L * (Ul[1] + Ul[4]), length(xs)) .+ abs(p.qx) .* (L / 2 .+ xs)
    V = c.V .+ abs(p.qy) .* (L / 2 .+ xs)
    M = c.M .+ abs(p.qy) .* (6 .* xs .^ 2 .+ 6L .* xs .+ L^2) ./ 12
    return (; N, V, M)
end

# Contraste por bloque en norma infinito: ‖a − b‖∞ ≤ rtol·A·‖b‖∞ + atol.
function contraste_bloque(nombre, categoria, a, b; rtol, amplificacion = 1.0, atol = 0.0)
    a, b = Float64.(collect(a)), Float64.(collect(b))
    tol = rtol * amplificacion * maximum(abs, b; init = 0.0) + atol
    return (; nombre, categoria, valor = maximum(abs, a .- b; init = 0.0), referencia = 0.0,
            tolerancia = tol, cumple = length(a) == length(b) && maximum(abs, a .- b; init = 0.0) <= tol)
end

"""
    comparar_calfem(sol, caso; hiperestatica) -> Vector{NamedTuple}

Contrasta la solución de FIM con los resultados de CALFEM del `caso`.
"""
function comparar_calfem(sol, caso; hiperestatica::Bool)
    res = caso["resultados"]
    rtol, κ = rtol_externo(sol)
    n = length(sol.u)
    gpn = sol.gpn
    uref = Float64.(res["desplazamientos"])
    rref = Float64.(res["reacciones"])
    cat_f = hiperestatica ? VE : CI
    # Residuos: cota absoluta 10·n·eps·max(|K||u| + |f|), evaluada con la
    # solución de FIM y con la de CALFEM.
    cres = 10 * n * eps() * max(maximum(abs.(sol.K) * abs.(sol.u) .+ abs.(sol.f)),
                                maximum(abs.(sol.K) * abs.(uref) .+ abs.(sol.f)))
    libres = sol.diagnostico.libres
    tras = [i for i in 1:n if gpn == 2 || (i - 1) % 3 < 2]
    gir = gpn == 3 ? [i for i in 1:n if (i - 1) % 3 == 2] : Int[]
    c = NamedTuple[
        contraste_bloque("desplazamientos (traslaciones) frente a CALFEM", VE, sol.u[tras], uref[tras]; rtol)]
    isempty(gir) || push!(c, contraste_bloque("giros frente a CALFEM", VE, sol.u[gir], uref[gir]; rtol))
    # Reacciones en los gdl prescritos: las nulas en teoría (|R| ≤ cota de
    # residuo en CALFEM) son residuos; el resto, por bloque.
    nulas = [g for g in sol.prescritos if abs(rref[g]) <= cres]
    reales = setdiff(sol.prescritos, nulas)
    # El error de r = K u − f se propaga desde u: |δr| ≲ rtol·(|K| U + |f|),
    # con U la escala de error de u coherente con la cota en norma.
    Ub = cota_bloque_u(sol)
    cota_r = abs.(sol.K) * Ub .+ abs.(sol.f)
    push!(c, contraste_bloque("reacciones en los gdl prescritos frente a CALFEM", cat_f, sol.r[reales], rref[reales];
                              rtol, atol = rtol * maximum(cota_r[reales])))
    isempty(nulas) || push!(c, (; nombre = "reacciones nulas en teoría (residuo, solo cota absoluta): gdl $(nulas)",
                                 categoria = RESIDUO, valor = maximum(abs, vcat(sol.r[nulas], rref[nulas])),
                                 referencia = 0.0, tolerancia = cres,
                                 cumple = all(abs.(sol.r[nulas]) .<= cres) && all(abs.(rref[nulas]) .<= cres)))
    push!(c, (; nombre = "r en los gdl libres (residuo, solo cota absoluta), FIM y CALFEM", categoria = RESIDUO,
              valor = maximum(abs, vcat(sol.r[libres], rref[libres])), referencia = 0.0, tolerancia = cres,
              cumple = all(abs.(sol.r[libres]) .<= cres) && all(abs.(rref[libres]) .<= cres)))
    # Esfuerzos por bloques, con la amplificación de su recuperación.
    componentes = gpn == 2 ? (:N,) : (:N, :V, :M)
    for comp in componentes
        fim = reduce(vcat, [getfield(s, comp) for s in sol.esf])
        ref = reduce(vcat, [Float64.(e[String(comp)]) for e in res["esfuerzos"]])
        cot = reduce(vcat, [getfield(cotas_esfuerzos_calfem(sol, k, Ub), comp) for k in eachindex(sol.esf)])
        amp = max(maximum(cot) / max(maximum(abs, ref), floatmin()), 1.0)
        push!(c, contraste_bloque("$(comp) en los puntos de cálculo frente a CALFEM", cat_f, fim, ref;
                                  rtol, amplificacion = amp))
    end
    # Abscisas de cálculo idénticas (redondeo de range).
    xs = reduce(vcat, [s.x for s in sol.esf]); xr = reduce(vcat, [Float64.(e["x"]) for e in res["esfuerzos"]])
    push!(c, contraste_bloque("abscisas de los puntos de cálculo", CI, xs, xr; rtol = 100eps()))
    return c, κ
end
