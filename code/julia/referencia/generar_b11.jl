# Genera data/referencia/b11.json: B-11, viga empotrada–apoyada con carga uniforme w (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b11.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

destino = escribir_viga_uniforme("b11", "Viga empotrada–apoyada con carga uniforme w", resolver_b11, comprobar_b11,
                                 AnaliticaDistribuidas.b11, DATOS_B11;
                                 apoyos = ["x = 0: empotramiento", "x = L: deslizadera"],
                                 generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
