# Genera data/referencia/b09.json: B-09, voladizo con carga uniforme w (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b09.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

destino = escribir_viga_uniforme("b09", "Voladizo con carga uniforme w", resolver_b09, comprobar_b09,
                                 AnaliticaDistribuidas.b09, DATOS_B09;
                                 apoyos = ["x = 0: empotramiento"],
                                 generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
