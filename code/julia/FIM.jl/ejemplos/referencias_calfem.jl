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
# Qué se contrasta y qué no:
# - se contrastan desplazamientos y giros nodales, reacciones, residuos y
#   N, V y M (`es` de bar2s/beam2s) en los puntos de cálculo; en exs_beam2,
#   también el vector de cargas con las nodales equivalentes;
# - NO se contrastan `edi` (desplazamientos locales en el interior de los
#   elementos: claves `u_local` y `v_local` del JSON) ni `eci` (abscisas de
#   los puntos: clave `x`); las abscisas solo se comparan como consistencia
#   interna, para asegurar que los esfuerzos se evalúan en los mismos puntos.
#
# El modelo de FIM se construye con sus propias funciones de topología: los
# grados de libertad con `numerar_gdl` y `gdl_elemento`, y las coordenadas
# con `coordenadas_elemento`, desde los nudos y la conectividad (en
# exs_beam2 los pilares van de la cabeza a la base). Se exige que coincidan
# exactamente con el edof y los ex/ey del JSON. Limitación: en B-07 el JSON
# no da los nudos de cada elemento y el par (i, j) se deduce del propio edof,
# así que esa parte del contraste es en parte tautológica (sí comprueba
# coordenadas_elemento frente a ex/ey); en B-24 el par sale de la clave
# `nudos` del JSON y el contraste es completo.
#
# Tolerancias (contraste entre dos implementaciones), COMPONENTE A COMPONENTE
# y con un único modelo de error:
# - escala de error de cada desplazamiento U_j = Ub_j + √n·‖u‖∞:
#   · Ub_j (`cota_bloque_u`) es la escala del error de FIM (Cholesky estable
#     con el análisis escalado: estimación en las variables escaladas
#     u_j√K_jj);
#   · √n·‖u‖∞ ≥ ‖u‖₂ es la del de CALFEM (LU de numpy sobre K_LL sin
#     escalar: ‖δu‖₂ ≲ κ₂·eps·‖u‖₂), también en los gdl rígidos, donde Ub no
#     basta (H-2 de la revisión de N2d);
#   · son ESTIMACIONES con margen ×20 (rtol = 2·(10κ + 50)·eps frente al
#     κ·eps de las cotas teóricas), no cotas rigurosas;
#   · U_j no es dimensionalmente homogénea: suma metros y radianes en
#     ‖u‖∞ (la norma de la LU sin escalar mezcla las componentes de u). Es
#     válida como desigualdad numérica en SI, que es el sistema de todos los
#     datos (N-2 de la segunda comprobación);
# - |u_FIM − u_CALFEM|_j ≤ rtol·U_j, con rtol = 2·rtol_resolucion(κ) y
#   κ = max(κ̃, κ₂(K_LL)) (`rtol_externo`);
# - reacciones: rtol·(|K| U + |f|) en cada gdl; N, V y M: rtol por la cota
#   de su recuperación en cada punto (Hermite y solución particular,
#   `cotas_esfuerzos_calfem`) con la misma escala U;
# - residuos (r en los gdl libres y reacciones nulas en teoría, como R_X del
#   brazo con solo pesos verticales): SOLO cota absoluta, fila a fila
#   (`cota_residuo`, en las unidades de cada fila: N o N·m), con la solución
#   de FIM y con la de CALFEM.
#
# Clasificación (criterio de N2: lo decide el metatest): en los casos
# hiperestáticos (exs_bar2, exs_beam2) desplazamientos, reacciones y
# esfuerzos son verificación externa; en el brazo isostático (B-24), solo los
# desplazamientos (los esfuerzos y reacciones salen de la estática).
# Limitación: la categoría se asigna por bloques (traslaciones, giros,
# reacciones, N, V, M), no componente a componente.
#
# Requiere haber incluido ejemplos/benchmarks_basicos.jl,
# benchmarks_distribuidas.jl y benchmarks_porticos.jl.

using FIM
using LinearAlgebra: cond, Symmetric

# Verificación frente a una implementación externa: en los metatests se
# trata como la independiente (debe fallar con el motor perturbado).
const VE = "verificacion_externa"
const RESIDUO = "residuo"

# Par de nudos (base 1) de un elemento: del JSON si lo da; si no, del edof.
function _nudos_elemento(el, gpn)
    haskey(el, "nudos") && return Tuple(Int.(el["nudos"]))
    g = Int.(el["edof"])
    return ((g[1] - 1) ÷ gpn + 1, (g[gpn+1] - 1) ÷ gpn + 1)
end

"""
    resolver_caso_calfem(caso; fE1 = 1.0, mutacion = :ninguna) -> NamedTuple

Resuelve con FIM.jl el modelo de un caso de las referencias de CALFEM. Los
gdl y las coordenadas de cada elemento salen de `numerar_gdl`,
`gdl_elemento` y `coordenadas_elemento`, y deben coincidir con el edof y
los ex/ey del JSON. `fE1` multiplica E del primer elemento. Mutaciones (solo
en los metatests): `:fe_momentos_signo` cambia el signo de los momentos de
las cargas nodales equivalentes; `:sentido_esfuerzos` recupera los
esfuerzos con cada elemento recorrido de j a i; `:ybar_menos90` los recupera
con ȳ = x̄ girado −90° (en lugar de +90°); `:signo_V` cambia el signo de V
solo en la recuperación. En las tres últimas u y r no cambian.
"""
function resolver_caso_calfem(caso; fE1 = 1.0, mutacion = :ninguna)
    mutacion in (:ninguna, :fe_momentos_signo, :sentido_esfuerzos, :ybar_menos90, :signo_V) ||
        throw(ArgumentError("mutación desconocida: $mutacion"))
    m = caso["modelo"]
    gpn = m["gdl_por_nudo"]
    datos = get(m, "datos", Dict{String,Any}())
    nudos = haskey(m, "nudos") ? m["nudos"] : m["nudos_2d"]
    nn = length(nudos)
    coord = reduce(vcat, [Float64.(p)' for p in nudos])
    gdl = numerar_gdl(nn, gpn)
    ndof = gpn * nn
    #region calfem_modelo
    K = zeros(ndof, ndof)
    f = Float64.(m["cargas_nodales"])
    props = NamedTuple[]
    for (k, el) in enumerate(m["elementos"])
        par = _nudos_elemento(el, gpn)
        g = gdl_elemento(gdl, par)
        ex, ey = coordenadas_elemento(coord, par)
        (g == Int.(el["edof"]) && ex == Float64.(el["ex"]) && ey == Float64.(el["ey"])) ||
            error("elemento $k: la topología de FIM no coincide con el edof o los ex/ey del JSON")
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
    npts = [length(e["x"]) for e in caso["resultados"]["esfuerzos"]]
    sol = (; K, f, u, r, props, prescritos, gpn, gdl, coord, diagnostico = diagnosticar_rigidez(K, prescritos))
    esf = esfuerzos_calfem(sol, npts; invertir = mutacion === :sentido_esfuerzos, ybar_menos90 = mutacion === :ybar_menos90)
    if mutacion === :signo_V && gpn == 3
        esf = [merge(e, (V = -e.V,)) for e in esf]                       # solo en el metatest
    end
    return merge(sol, (esf = esf,))
end

"""
    esfuerzos_calfem(sol, npts; invertir = false, ybar_menos90 = false)

N (barras) o N, V y M (vigas) de cada elemento en `npts[k]` puntos
equidistantes, como `bar2s`/`beam2s`. Con `invertir = true` (metatest) cada
elemento se recorre de j a i: cargas locales con el signo cambiado y los
puntos en orden inverso respecto de i. Con `ybar_menos90 = true`
(metatest) los desplazamientos locales se toman con ȳ = x̄ girado −90°:
ū = T'u con la fila de ȳ cambiada de signo, es decir, ue' = Tᵀ D T ue con
D = diag(1, −1, 1, 1, −1, 1) (cambia v̄ y no ū ni φ).
"""
function esfuerzos_calfem(sol, npts; invertir = false, ybar_menos90 = false)
    return map(enumerate(sol.props)) do (k, p)
        npt = npts[k]
        ex, ey, ue = p.ex, p.ey, sol.u[p.g]
        if invertir
            ex, ey = reverse(ex), reverse(ey)
            ue = vcat(ue[sol.gpn+1:end], ue[1:sol.gpn])
        end
        if ybar_menos90 && sol.gpn == 3
            T = transformacion_viga2d(ex, ey)
            ue = transpose(T) * ([1, -1, 1, 1, -1, 1] .* (T * ue))
        end
        if sol.gpn == 2
            (x = collect(range(0, geometria_barra2d(ex, ey)[1]; length = npt)),
             N = fill(esfuerzos_barra2d(ex, ey, ue; E = p.E, A = p.A), npt))
        else
            s = invertir ? -1.0 : 1.0
            esfuerzos_viga2d(ex, ey, ue; E = p.E, A = p.A, I = p.I, qx = s * p.qx, qy = s * p.qy, n = npt)
        end
    end
end

"""
    rtol_externo(sol) -> (rtol, κ̃, κ₂)

Tolerancia relativa del contraste con CALFEM: 2·rtol_resolucion(κ) con
κ = max(κ̃ escalado de FIM, κ₂ de K_LL sin escalar, que es el que gobierna
la resolución LU de CALFEM).
"""
function rtol_externo(sol)
    libres = sol.diagnostico.libres
    κs = sol.diagnostico.condicion
    κ2 = cond(Symmetric(sol.K[libres, libres]))
    return (2 * rtol_resolucion(max(κs, κ2)), κs, κ2)
end

"""
    escala_error_externa(sol) -> U

Escala de error de cada desplazamiento válida para las dos resoluciones:
U_j = Ub_j + √n·‖u‖∞ (véase la cabecera).
"""
escala_error_externa(sol) = cota_bloque_u(sol) .+ sqrt(length(sol.u)) * maximum(abs, sol.u)

# Cota de redondeo, punto a punto, de N, V y M recuperados en un elemento a
# partir de la escala de error U de sus desplazamientos, más la solución
# particular de la carga repartida.
function cotas_esfuerzos_calfem(sol, k, U)
    p = sol.props[k]
    xs = sol.esf[k].x
    L = geometria_barra2d(p.ex, p.ey)[1]
    if sol.gpn == 2
        Ul = abs.(transformacion_barra2d(p.ex, p.ey)) * U[p.g]
        return (N = fill(p.E * p.A / L * (Ul[1] + Ul[3]), length(xs)),)
    end
    c = cotas_esfuerzos_elemento(p.ex, p.ey, U[p.g]; E = p.E, I = p.I, xs = xs)
    Ul = abs.(transformacion_viga2d(p.ex, p.ey)) * U[p.g]
    N = fill(p.E * p.A / L * (Ul[1] + Ul[4]), length(xs)) .+ abs(p.qx) .* (L / 2 .+ xs)
    V = c.V .+ abs(p.qy) .* (L / 2 .+ xs)
    M = c.M .+ abs(p.qy) .* (6 .* xs .^ 2 .+ 6L .* xs .+ L^2) ./ 12
    return (; N, V, M)
end

"""
    contraste_componentes(nombre, categoria, a, b; atol) -> NamedTuple

|a_i − b_i| ≤ atol_i para cada componente. `valor` es la máxima
diferencia y `margen` el máximo de |a_i − b_i|/atol_i (≤ 1 si cumple).
"""
function contraste_componentes(nombre, categoria, a, b; atol)
    a, b = Float64.(collect(a)), Float64.(collect(b))
    t = atol isa Number ? fill(Float64(atol), length(b)) : Float64.(collect(atol))
    iguales = length(a) == length(b) == length(t)
    d = iguales ? abs.(a .- b) : [Inf]
    return (; nombre, categoria, valor = maximum(d; init = 0.0), referencia = 0.0,
            tolerancia = minimum(t; init = Inf),
            margen = maximum((di == 0 ? 0.0 : di / ti for (di, ti) in zip(d, iguales ? t : [1.0])); init = 0.0),
            cumple = iguales && all(d .<= t))
end

"""
    comparar_calfem(sol, caso; hiperestatica) -> (contrastes, info)

Contrasta la solución de FIM con los resultados de CALFEM del `caso`.
`info = (rtol, kappa_escalado, kappa2, margen)`, con `margen` el máximo de
|diferencia|/tolerancia de todos los contrastes.
"""
function comparar_calfem(sol, caso; hiperestatica::Bool)
    res = caso["resultados"]
    rtol, κs, κ2 = rtol_externo(sol)
    n = length(sol.u)
    gpn = sol.gpn
    uref = Float64.(res["desplazamientos"])
    rref = Float64.(res["reacciones"])
    cat_f = hiperestatica ? VE : CI
    U = escala_error_externa(sol)
    # Residuos: cota absoluta fila a fila con la solución de FIM y la de CALFEM.
    cres_fim = cota_residuo(sol.K, sol.u, sol.f)
    cres_ext = cota_residuo(sol.K, uref, sol.f)
    cres = max.(cres_fim, cres_ext)
    libres = sol.diagnostico.libres
    tras = [i for i in 1:n if gpn == 2 || (i - 1) % 3 < 2]
    gir = gpn == 3 ? [i for i in 1:n if (i - 1) % 3 == 2] : Int[]
    c = NamedTuple[
        contraste_componentes("desplazamientos (traslaciones) frente a CALFEM", VE, sol.u[tras], uref[tras];
                              atol = rtol .* U[tras])]
    isempty(gir) || push!(c, contraste_componentes("giros frente a CALFEM", VE, sol.u[gir], uref[gir];
                                                   atol = rtol .* U[gir]))
    # Reacciones en los gdl prescritos: las nulas en teoría (|R| dentro de la
    # cota de residuo) son residuos; el resto, gdl a gdl.
    nulas = [g for g in sol.prescritos if abs(rref[g]) <= cres[g]]
    reales = setdiff(sol.prescritos, nulas)
    cota_r = abs.(sol.K) * U .+ abs.(sol.f)
    push!(c, contraste_componentes("reacciones en los gdl prescritos frente a CALFEM", cat_f, sol.r[reales], rref[reales];
                                   atol = rtol .* cota_r[reales]))
    isempty(nulas) || push!(c, contraste_componentes("reacciones nulas en teoría (residuo, solo cota absoluta fila a fila): gdl $(nulas)",
                                                     RESIDUO, vcat(sol.r[nulas], rref[nulas]), zeros(2length(nulas));
                                                     atol = vcat(cres[nulas], cres[nulas])))
    push!(c, contraste_componentes("r en los gdl libres (residuo, solo cota absoluta fila a fila), FIM y CALFEM", RESIDUO,
                                   vcat(sol.r[libres], rref[libres]), zeros(2length(libres));
                                   atol = vcat(cres[libres], cres[libres])))
    # Esfuerzos punto a punto, con la cota de su recuperación.
    componentes = gpn == 2 ? (:N,) : (:N, :V, :M)
    for comp in componentes
        fim = reduce(vcat, [getfield(s, comp) for s in sol.esf])
        ref = reduce(vcat, [Float64.(e[String(comp)]) for e in res["esfuerzos"]])
        cot = reduce(vcat, [getfield(cotas_esfuerzos_calfem(sol, k, U), comp) for k in eachindex(sol.esf)])
        push!(c, contraste_componentes("$(comp) en los puntos de cálculo frente a CALFEM", cat_f, fim, ref;
                                       atol = rtol .* cot))
    end
    # Abscisas de cálculo idénticas (redondeo de range): consistencia, no eci.
    xs = reduce(vcat, [s.x for s in sol.esf]); xr = reduce(vcat, [Float64.(e["x"]) for e in res["esfuerzos"]])
    push!(c, contraste_componentes("abscisas de los puntos de cálculo (mismos puntos; eci no se contrasta)", CI, xs, xr;
                                   atol = 100eps() * maximum(abs, xr)))
    margen = maximum(x.margen for x in c)
    return c, (rtol = rtol, kappa_escalado = κs, kappa2 = κ2, margen = margen)
end
