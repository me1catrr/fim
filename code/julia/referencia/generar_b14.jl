# Genera data/referencia/b14.json: B-14, pórtico de un vano con pilares
# biempotrados, y su límite de dintel rígido (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b14.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_porticos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_porticos.jl"))

ref(d) = AnaliticaPorticos.b14(; h = d.h, b = d.b, E = d.E, Ic = d.Ic, Ib = d.Ib, H = d.H)
d = DATOS_B14
s = resolver_b14(; d...)
a = ref(d)
g = s.gdl
# Límite de dintel rígido: Ib × 10⁴.
dl = merge(d, (Ib = d.Ib * 1e4,))
sl = resolver_b14(; dl...)
al = ref(dl)
cl = comprobar_b14(sl, al; dl...)
am = amplificacion_bloque_momentos(s, [p.E for p in s.props], e -> s.props[e].I)
destino = escribir_benchmark("b14", "Pórtico de un vano con pilares biempotrados y carga horizontal; límite de dintel rígido";
    hipotesis = HIPOTESIS_B14,
    modelo = (sistema = "computacional 2D (ADR-012)",
              nodos = "1 (0, 0), 2 (0, h), 3 (b, h), 4 (b, 0)",
              elementos = ["pilar 1→2", "dintel 2→3", "pilar 4→3"],
              contorno = "bases 1 y 4 empotradas; u_Y de 2 y 3 impedido (pilares axialmente rígidos)",
              carga = "H/2 según +X en los nudos 2 y 3"),
    datos = d,
    unidades = (h = "m", b = "m", E = "Pa", Ic = "m⁴", Ac = "m²", Ib = "m⁴", Ab = "m²", H = "N",
                k = "1", K = "N/m", K_limite = "N/m", relacion_limite = "1", Delta = "m", theta = "rad",
                M_pilar = "N·m", M_dintel = "N·m", M_pilar_izquierdo = "N·m", M_pilar_derecho = "N·m",
                V_pilar = "N", V_pilares = "N",
                R_base = (X = "N", M = "N·m"), R_bases = (X = "N", M = "N·m"),
                R_cabeza_Y = "N", U = "J",
                limite = (Ib = "m⁴", k = "1", K_matricial = "N/m", K_limite = "N/m",
                          relacion_matricial = "1", relacion_analitica = "1", uno_menos_relacion = "1")),
    analitica = a,
    matricial = (Delta = s.u[[g[2, 1], g[3, 1]]], theta = s.u[[g[2, 3], g[3, 3]]],
                 K = d.H / s.u[g[2, 1]],
                 M_pilar_izquierdo = s.esf[1].M, M_dintel = s.esf[2].M, M_pilar_derecho = s.esf[3].M,
                 V_pilares = [s.esf[1].V[1], s.esf[3].V[1]],
                 R_bases = (X = s.r[[g[1, 1], g[4, 1]]], M = s.r[[g[1, 3], g[4, 3]]]),
                 R_cabeza_Y = s.r[[g[2, 2], g[3, 2]]]),
    # Límite de dintel rígido (Ib × 10⁴): K/K∞ = (1 + 6k)/(4 + 6k) → 1.
    extra = (limite = (Ib = dl.Ib, k = al.k, K_matricial = dl.H / sl.u[sl.gdl[2, 1]], K_limite = al.K_limite,
              relacion_matricial = dl.H / sl.u[sl.gdl[2, 1]] / al.K_limite,
              relacion_analitica = al.relacion_limite, uno_menos_relacion = 3 / (6al.k + 4)),),
    comprobaciones = vcat(comprobar_b14(s, a; d...),
                          [merge(x, (nombre = "límite Ib × 10⁴: " * x.nombre,)) for x in cl]),
    tolerancias = merge(tolerancias_b14(s; d...), (amplificacion_esfuerzos = am,)),
    condicion = max(s.diagnostico.condicion, sl.diagnostico.condicion) * am,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["benchmarks_porticos.jl", "benchmarks_distribuidas.jl"])
println("escrito ", relpath(destino, RAIZ))
