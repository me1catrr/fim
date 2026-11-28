# Genera data/referencia/b05.json: B-05, barra empotrada–libre con carga
# axial uniforme y elementos lineales (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b05.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

d = DATOS_B05
s = resolver_b05(; d...)
a = AnaliticaDistribuidas.b05(; L = d.L, E = d.E, A = d.A, q = d.q, x = s.x)
g = s.gdl
destino = escribir_benchmark("b05", "Barra empotrada–libre con carga axial uniforme q";
    hipotesis = HIPOTESIS_B05,
    modelo = (sistema = "computacional 2D (ADR-012)",
              elementos = "$(d.n) barras articuladas (rigidez_barra2d), carga con cargas_nodales_equivalentes_barra2d",
              contorno = "nudo 1 fijo; u_Y de todos los nudos impedido", carga = "q uniforme según +X"),
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", q = "N/m", n = "elementos", x = "m", u = "m", u_L = "m",
                N_i = "N", N_j = "N", N = "N", R = "N", U = "J", U_h = "J"),
    analitica = merge((x = s.x,), a),
    matricial = (x = s.x, u = s.u[g[:, 1]], N_i = [N[1] for N in s.N], N_j = [N[2] for N in s.N],
                 R = s.r[g[1, 1]], U_h = s.f' * s.u / 2),
    comprobaciones = comprobar_b05(s, a; d...),
    tolerancias = tolerancias_b05(s; d...),
    # κ de reproducibilidad: el de K reducida por la amplificación de la
    # recuperación de N (m-7 de la revisión de N2b).
    condicion = s.diagnostico.condicion * amplificacion_bloque_barra(s; E = d.E, A = d.A, q = d.q),
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["benchmarks_distribuidas.jl"])
println("escrito ", relpath(destino, RAIZ))
