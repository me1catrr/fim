# Genera data/referencia/b22.json: B-22, brazo inclinado en el plano y–z con
# pesos verticales (ADR-012), y B-23, el mismo brazo con la conectividad
# invertida (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b22.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_porticos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_porticos.jl"))

d = DATOS_B22
sd = resolver_b22(; d...)
si = resolver_b22(; d..., invertir = true)
a = AnaliticaPorticos.b22(; L = d.L, alpha = d.alpha, E = d.E, A = d.A, I = d.I, P = d.P,
                          s = [d.L / 2, d.L], x = sd.s)
am = max(amplificacion_bloque_momentos(sd, sd.Es, e -> d.I), amplificacion_bloque_momentos(si, si.Es, e -> d.I))
resultados(s) = (u_local = (u = s.ul[:, 1], v = s.ul[:, 2], phi = s.ul[:, 3]),
                 u_fisicos = (u_y = [f[1] for f in s.fis], u_z = [f[2] for f in s.fis]),
                 N = [e.N[1] for e in s.esf], V = [e.V[1] for e in s.esf],
                 M_i = [e.M[1] for e in s.esf], M_j = [e.M[2] for e in s.esf],
                 # R_X es nula en teoría (solo pesos verticales): no se guarda,
                 # sería ruido de redondeo.
                 R = (Y = s.r[s.gdl[1, 2]], M = s.r[s.gdl[1, 3]]))
destino = escribir_benchmark("b22", "Brazo inclinado en el plano y–z con pesos verticales (B-22) y conectividad invertida (B-23)";
    hipotesis = HIPOTESIS_B22,
    modelo = (sistema = "geometría y cargas en el sistema global físico (plano y–z), cálculo en el computacional 2D (ADR-012)",
              geometria = "nudos (y, z) = (s sen α, −s cos α), s = 0 … L; empotramiento en el eje (s = 0)",
              elementos = "$(d.n) elementos viga-pórtico; B-22 de dentro afuera, B-23 de fuera adentro",
              carga = "pesos (0, −P, 0) en s = L/2 y s = L"),
    datos = d,
    unidades = (L = "m", alpha = "rad", E = "Pa", A = "m²", I = "m⁴", P = "N", n = "elementos",
                s = "m", u = "m", v = "m", phi = "rad", u_X = "m", u_Y = "m", u_y = "m", u_z = "m",
                N_tramo = "N", V_tramo = "N", N = "N", V = "N", M = "N·m", M_i = "N·m", M_j = "N·m",
                M_empotramiento = "N·m", salto_V = "N", V_punta = "N",
                R = (X = "N", Y = "N", M = "N·m"), delta_normal_punta = "m"),
    analitica = merge((s = sd.s,), a),
    matricial = (s = sd.s, directa = resultados(sd), invertida = resultados(si)),
    comprobaciones = vcat(comprobar_b22(sd, a; d...), comprobar_b22(si, a; d...)),
    tolerancias = merge(tolerancias_b22(sd; d...), (amplificacion_esfuerzos = am,)),
    condicion = sd.diagnostico.condicion * am,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["benchmarks_porticos.jl", "benchmarks_distribuidas.jl"])
println("escrito ", relpath(destino, RAIZ))
