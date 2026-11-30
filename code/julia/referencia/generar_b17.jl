# Genera data/referencia/b17.json: B-17, barra empotrada–libre con carga
# axial lineal q(x) = q₀x/L y elementos lineales (convergencia de la
# energía, pendiente 2), con el bloque `gauss` (puntos, pesos y errores
# sobre monomios, G-1) para el interactivo I2 y la figura F05-05 (ADR-002;
# contrato-n4.md §6).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b17.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-29"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "integracion.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "integracion.jl"))

d = DATOS_B17
c, serie, ref = comprobar_b17(; d...)
sa = _sub(serie, ASINTOTICA_B17)
p, res = pendiente_convergencia(sa.h, sa.error)
# Desplazamientos nodales por malla: FIM y analíticos (contrato §6; H9).
u_nodales = [let s = resolver_b17(n; d...)
                 (n_el = n, x = s.x, u_fim = s.u_nudos, u_analitica = AnaliticaIntegracion.b17(; d..., x = s.x).u)
             end for n in MALLAS_B17]
gauss = [let (ξ, w) = puntos_gauss_legendre(n)
             # Por debajo del grado 2n el error es ruido de redondeo: no se
             # guarda (solo si cumple la tolerancia del contrato, 64·eps).
             (n = n, xi = ξ, w = w, exacta_hasta_grado = 2n - 1,
              exacta_comprobada = all(abs(sum(w .* ξ .^ k) - AnaliticaIntegracion.monomio(k)) <= 64eps() for k in 0:2n-1),
              # Convenio: exacta − cuadratura (positivo), adimensional (H10).
              error_grado_2n = AnaliticaIntegracion.monomio(2n) - sum(w .* ξ .^ (2n)))
         end for n in 1:5]
amp = amplificacion_errores([serie], [ref.U])          # ref/máx|error| (malla más gruesa; véase el docstring)
destino = escribir_benchmark("b17", "Convergencia: barra con carga axial lineal y elementos lineales (B-17)";
    hipotesis = HIPOTESIS_N4,
    modelo = (geometria = "barra en el eje X₂D, empotrada en x = 0, libre en x = L",
              elementos = "n_el elementos lineales iguales (mallas $(MALLAS_B17))",
              carga = "q(x) = q₀x/L axil; vector consistente con integrar_gauss de 2 puntos (exacto: grado 2)"),
    datos = d,
    unidades = (L = "m", E = "Pa", A = "m²", q0 = "N/m", h = "m", U = "J", U_h = "J", error = "J", x = "m",
                u_fim = "m", u_analitica = "m", xi = "adimensional", w = "adimensional",
                error_grado_2n = "adimensional; convenio ∫₋₁¹ ξ^(2n) dξ − Σ wᵢ ξᵢ^(2n) (exacta − cuadratura, > 0)"),
    analitica = (U = ref.U, u = "q₀(L²x/2 − x³/6)/(EA·L)"),
    matricial = (n_el = serie.n_el, h = serie.h, U_h = serie.U_h, error_energia = serie.error,
                 kappa = serie.kappa, rama_asintotica = ASINTOTICA_B17, pendiente = p, residuo_ajuste = res,
                 no_comparar_valor = ["pendiente", "residuo_ajuste"], nota_no_comparar_valor = "pendiente y residuo_ajuste se recalculan a partir de los errores guardados (rama_asintotica); comprobar_referencias no los compara en valor y los vigila un test",
                 desplazamientos_nodales = u_nodales),
    comprobaciones = c,
    tolerancias = merge(tolerancias_benchmark(maximum(serie.kappa); desplazamiento = d.q0 * d.L^2 / (d.E * d.A),
                                              energia = d.q0^2 * d.L^3 / (d.E * d.A)),
                        (pendiente = "± 0,1 (contrato N4 §5)", amplificacion_errores = amp)),
    condicion = maximum(serie.kappa) * amp,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["integracion.jl", "benchmarks_distribuidas.jl"],
    extra = (gauss = gauss, contrato = "planificacion/contrato-n4.md (autorizado el 2026-11-29)"))
println("escrito ", relpath(destino, RAIZ))
