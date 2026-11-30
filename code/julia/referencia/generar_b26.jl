# Genera data/referencia/b26.json: B-26, barra de sección lineal
# A(x) = A₀(1 − c x/L) con carga de tracción en la punta; convergencia de
# u(L) con integración exacta (= prismáticos de A central) y con A en el
# extremo del elemento (contrato-n4.md §4 y §6; ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b26.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-29"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "integracion.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "integracion.jl"))

d = DATOS_B26
c, se, ref = comprobar_b26(; d...)
bloque(s) = (a = _sub(s, ASINTOTICA_B26);
             (n_el = s.n_el, h = s.h, u_h = s.valor, error = s.error, U_h = s.U_h, kappa = s.kappa,
              rama_asintotica = ASINTOTICA_B26, pendiente = pendiente_convergencia(a.h, abs.(a.error))[1],
              residuo_ajuste = pendiente_convergencia(a.h, abs.(a.error))[2],
              no_comparar_valor = ["pendiente", "residuo_ajuste"], nota_no_comparar_valor = "pendiente y residuo_ajuste se recalculan a partir de los errores guardados (rama_asintotica); comprobar_referencias no los compara en valor y los vigila un test"))
κ = maximum(maximum(s.kappa) for s in se)
amp = amplificacion_errores(collect(se), fill(ref.u_L, 3))   # ref/máx|error| (malla más gruesa; véase el docstring)
destino = escribir_benchmark("b26", "Barra de sección variable A(x) = A₀(1 − c x/L) (B-26)";
    hipotesis = HIPOTESIS_N4,
    modelo = (geometria = "barra en el eje X₂D, empotrada en x = 0, carga P de tracción en x = L",
              elementos = "n_el elementos lineales iguales (mallas $(MALLAS_B26))",
              variantes = (integrada = "rigidez_local_barra2d_integrada con 1 punto de Gauss (exacta: B constante, A lineal)",
                           prismatica = "rigidez_local_barra2d con A en el centro del elemento (coincide con la integrada)",
                           extremo = "rigidez_local_barra2d con A en el nudo inicial (pendiente 1)")),
    datos = d,
    unidades = (L = "m", E = "Pa", A0 = "m²", c = "adimensional", P = "N", h = "m", u_L = "m", u_h = "m",
                error = "m", U = "J", U_h = "J"),
    analitica = (u_L = ref.u_L, U = ref.U),
    matricial = (integrada = bloque(se.integrada), prismatica = bloque(se.prismatica), extremo = bloque(se.extremo)),
    comprobaciones = c,
    tolerancias = merge(tolerancias_benchmark(κ; desplazamiento = d.P * d.L / (d.E * d.A0)),
                        (pendiente = "± 0,1 (contrato N4 §5)", amplificacion_errores = amp)),
    condicion = κ * amp,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["integracion.jl", "benchmarks_distribuidas.jl"],
    extra = (contrato = "planificacion/contrato-n4.md (autorizado el 2026-11-29)",))
println("escrito ", relpath(destino, RAIZ))
