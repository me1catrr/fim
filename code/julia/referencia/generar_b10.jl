# Genera data/referencia/b10.json: B-10, viga biapoyada con carga uniforme w (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b10.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

destino = escribir_viga_uniforme("b10", "Viga biapoyada con carga uniforme w", resolver_b10, comprobar_b10,
                                 AnaliticaDistribuidas.b10, DATOS_B10;
                                 apoyos = ["x = 0: articulación", "x = L: deslizadera"],
                                 generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
