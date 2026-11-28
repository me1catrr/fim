# Genera data/referencia/b04.json: B-04, barra empotrada–libre con carga
# axial (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b04.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

d = DATOS_B04
s = resolver_b04(; d...)
a = AnaliticaBasicos.b04(; d...)
g = s.gdl
destino = escribir_benchmark("b04", "Barra empotrada–libre con carga axial P en el extremo";
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", P = "N", delta = "m", u_X = "m", u_Y = "m", N = "N",
                R = "N", U = "J"),
    analitica = a,
    matricial = (delta = s.u[g[2, 1]], N = s.N, R = (X = s.r[g[1, 1]],)),
    comprobaciones = comprobar_b04(s, a; d...),
    condicion = s.diagnostico.condicion,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
