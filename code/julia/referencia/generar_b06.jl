# Genera data/referencia/b06.json: B-06, celosía simétrica de dos barras con
# carga vertical en el vértice (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b06.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

d = DATOS_B06
s = resolver_b06(; d...)
a = AnaliticaBasicos.b06(; d...)
g = s.gdl
destino = escribir_benchmark("b06", "Celosía simétrica de dos barras, carga vertical P en el vértice";
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", P = "N", theta = "rad", N = "N", delta = "m",
                v_vertice = "m", u_vertice = "m", R_izq = "N", R_der = "N", U = "J"),
    analitica = a,
    # El desplazamiento horizontal del vértice es nulo por simetría: no se
    # guarda (sería ruido de redondeo).
    matricial = (N = s.N, v_vertice = s.u[g[3, 2]],
                 R_izq = (X = s.r[g[1, 1]], Y = s.r[g[1, 2]]),
                 R_der = (X = s.r[g[2, 1]], Y = s.r[g[2, 2]])),
    comprobaciones = comprobar_b06(s, a; d...),
    condicion = s.diagnostico.condicion,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
