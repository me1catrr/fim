# Genera data/referencia/b08.json: B-08, voladizo con carga puntual en el
# extremo, con n elementos de viga (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b08.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

d = DATOS_B08
s = resolver_b08(; d...)
a = AnaliticaBasicos.b08(; L = d.L, E = d.E, I = d.I, P = d.P, x = s.x)
g = s.gdl
am = amplificacion_hermite(s; E = d.E, I = d.I)
destino = escribir_benchmark("b08", "Voladizo con carga puntual P en el extremo";
    hipotesis = HIPOTESIS_B08,
    modelo = (sistema = "computacional 2D (ADR-012)", nodos = "n + 1 nudos equidistantes en (x, 0)",
              elementos = "n elementos viga-pórtico (rigidez_viga2d) de longitud L/n",
              contorno = "nudo 1 empotrado", carga = "P hacia abajo en el nudo n + 1"),
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", I = "m⁴", P = "N", n = "elementos", x = "m",
                delta = "m", theta = "rad", v = "m", phi = "rad", V = "N", M = "N·m",
                M_empotramiento = "N·m", R = "N, N·m", U = "J", amplificacion_hermite = "1"),
    analitica = merge((x = s.x,), a),
    # M en el extremo libre es nulo: no se guarda (sería ruido de redondeo).
    matricial = (x = s.x, v = s.u[g[:, 2]], phi = s.u[g[:, 3]],
                 V = [e.V[1] for e in s.esf], M = [e.M[1] for e in s.esf],
                 R = (Y = s.r[g[1, 2]], M = s.r[g[1, 3]])),
    comprobaciones = comprobar_b08(s, a; d...),
    tolerancias = merge(tolerancias_b08(s; d...), (amplificacion_hermite = am,)),
    # κ de reproducibilidad: el de K reducida por la amplificación de la
    # recuperación de M y V con Hermite (cancelación, R3).
    condicion = s.diagnostico.condicion * am,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA)
println("escrito ", relpath(destino, RAIZ))
