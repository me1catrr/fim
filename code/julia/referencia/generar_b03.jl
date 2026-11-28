# Genera data/referencia/b03.json: B-03, dos muelles en serie (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b03.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

d = DATOS_B03
s = resolver_b03(; d...)
a = AnaliticaBasicos.b03(; d...)
destino = escribir_benchmark("b03", "Dos muelles en serie, extremo fijo, fuerza F en el extremo libre";
    hipotesis = HIPOTESIS_B03,
    modelo = (gdl = "u₁, u₂, u₃ según X", elementos = ["muelle k1: 1–2", "muelle k2: 2–3"],
              contorno = "u₁ = 0", carga = "F en el nudo 3 (+X)"),
    datos = d,
    unidades = (k1 = "N/m", k2 = "N/m", F = "N", u2 = "m", u3 = "m", N1 = "N", N2 = "N", R1 = "N",
                k_equivalente = "N/m", U = "J"),
    analitica = a,
    matricial = (u2 = s.u[2], u3 = s.u[3], N1 = s.N1, N2 = s.N2, R1 = s.r[1]),
    comprobaciones = comprobar_b03(s, a; d...),
    tolerancias = tolerancias_b03(s; d...),
    condicion = s.diagnostico.condicion,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
