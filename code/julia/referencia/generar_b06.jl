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
    hipotesis = HIPOTESIS_B06,
    modelo = (sistema = "computacional 2D (ADR-012)",
              nodos = "apoyos (−L cos θ, 0) y (L cos θ, 0); vértice (0, L sen θ)",
              elementos = ["barra articulada 1–3", "barra articulada 2–3"],
              contorno = "apoyos 1 y 2 articulados fijos", carga = "P hacia abajo en el vértice 3"),
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", I_seccion = "m⁴", P = "N", theta = "rad", N = "N", delta = "m",
                v_vertice = "m", u_vertice = "m", R_izq = "N", R_der = "N", U = "J",
                pandeo = (P_cr = "N", relacion = "1")),
    analitica = a,
    # El desplazamiento horizontal del vértice es nulo por simetría: no se
    # guarda (sería ruido de redondeo).
    matricial = (N = s.N, v_vertice = s.u[g[3, 2]],
                 R_izq = (X = s.r[g[1, 1]], Y = s.r[g[1, 2]]),
                 R_der = (X = s.r[g[2, 1]], Y = s.r[g[2, 2]])),
    comprobaciones = comprobar_b06(s, a; d...),
    tolerancias = tolerancias_b06(s; d...),
    condicion = s.diagnostico.condicion,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
