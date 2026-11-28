# Genera data/referencia/b12.json: B-12, viga continua de dos vanos iguales con carga uniforme w (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b12.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

destino = escribir_viga_uniforme("b12", "Viga continua de dos vanos iguales con carga uniforme w", resolver_b12, comprobar_b12,
                                 AnaliticaDistribuidas.b12, DATOS_B12;
                                 apoyos = ["x = 0: articulación", "x = L: deslizadera", "x = 2L: deslizadera"],
                                 generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
