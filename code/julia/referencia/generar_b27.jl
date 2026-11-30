# Genera data/referencia/b27.json: B-27, voladizo de canto variable con
# I(x) = I₀(1 − c x/L)³ (sintético; su incorporación a E05 está pendiente de
# D2): convergencia de δ con Hermite y 3 o 2 puntos de Gauss y con
# elementos prismáticos, y modo espurio con 1 punto (contrato-n4.md §4 y
# §6; ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b27.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-29"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "integracion.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "integracion.jl"))

d = DATOS_B27
c, se, ref, sub = comprobar_b27(; d...)
bloque(s) = (a = _sub(s, ASINTOTICA_B27);
             (n_el = s.n_el, h = s.h, delta_h = s.valor, error = s.error, U_h = s.U_h, kappa = s.kappa,
              rama_asintotica = ASINTOTICA_B27, pendiente = pendiente_convergencia(a.h, abs.(a.error))[1],
              residuo_ajuste = pendiente_convergencia(a.h, abs.(a.error))[2],
              no_comparar_valor = ["pendiente", "residuo_ajuste"], nota_no_comparar_valor = "pendiente y residuo_ajuste se recalculan a partir de los errores guardados (rama_asintotica); comprobar_referencias no los compara en valor y los vigila un test"))
κ = maximum(maximum(s.kappa) for s in se)
amp = amplificacion_errores(collect(se), fill(ref.delta, 3))   # ref/máx|error| (malla más gruesa; véase el docstring)
destino = escribir_benchmark("b27", "Voladizo de canto variable, I(x) = I₀(1 − c x/L)³ (B-27, sintético)";
    hipotesis = vcat(HIPOTESIS_N4, ["sección rectangular de ancho constante y canto lineal: A ∝ (1 − c x/L), I ∝ (1 − c x/L)³"]),
    modelo = (geometria = "voladizo en el eje X₂D, empotrado en x = 0, carga P según −Y en x = L",
              elementos = "n_el elementos viga-pórtico iguales (mallas $(MALLAS_B27); rama asintótica $(ASINTOTICA_B27))",
              variantes = (gauss3 = "rigidez_local_viga2d_integrada con 3 puntos (exacta: grado 5)",
                           gauss2 = "rigidez_local_viga2d_integrada con 2 puntos (subintegrada; conserva la pendiente 4)",
                           prismatica = "rigidez_local_viga2d con A e I en el centro del elemento (pendiente 2)",
                           gauss1 = "1 punto: modo espurio (solo se comprueba el rango y su detección)"),
              aviso = "Benchmark sintético: c, h₀ e I₀ son parámetros SIN, sin atribución a La Africana; su incorporación a E05 depende de la decisión D2"),
    datos = d,
    unidades = (L = "m", E = "Pa", A0 = "m²", I0 = "m⁴", c = "adimensional", P = "N", h = "m", delta = "m",
                delta_h = "m", error = "m", U = "J", U_h = "J"),
    analitica = (delta = ref.delta, U = ref.U),
    matricial = (gauss3 = bloque(se.gauss3), gauss2 = bloque(se.gauss2), prismatica = bloque(se.prismatica),
                 gauss1 = sub),
    comprobaciones = c,
    tolerancias = merge(tolerancias_benchmark(κ; desplazamiento = d.P * d.L^3 / (d.E * d.I0)),
                        (pendiente = "± 0,1 (contrato N4 §5)", amplificacion_errores = amp,
                         suelo = "error de la malla más fina ≥ 10³·rtol_resolucion(κ)·|δ|")),
    condicion = κ * amp,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["integracion.jl", "benchmarks_distribuidas.jl"],
    extra = (contrato = "planificacion/contrato-n4.md (autorizado el 2026-11-29)",))
println("escrito ", relpath(destino, RAIZ))
