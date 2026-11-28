# Genera data/referencia/b25.json: B-25, voladizo inclinado (brazo derecho
# β = α e izquierdo β = π − α) empotrado en el eje, con peso propio
# q = ρgA y pesos verticales en la mitad y en la punta (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b25.jl

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "colector.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_porticos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "colector.jl"))

d = DATOS_B25
sd = resolver_b25(; d...)
si = resolver_b25(; d..., lado = :izquierdo)
ad, ai = ref_b25(sd; d...), ref_b25(si; d...)
am = max(amplificacion_bloque_momentos(sd, sd.Es, e -> d.I), amplificacion_bloque_momentos(si, si.Es, e -> d.I))

# Analítica en los nudos (las funciones N, V y M se evalúan a cada lado).
analitica(a, s) = (beta = s.beta, q = s.q, q_t = a.q_t, q_a = a.q_a, s = s.s,
                   v = a.v, phi = a.phi, u = a.u, u_y = a.u_y, u_z = a.u_z,
                   N_empotramiento = a.N_empotramiento, V_empotramiento = a.V_empotramiento,
                   M_empotramiento = a.M_empotramiento,
                   # R_X es nula en teoría (solo cargas verticales): no se guarda.
                   R = (Y = a.R.Y, M = a.R.M),
                   delta_normal_punta = a.delta_normal_punta, giro_punta = a.giro_punta,
                   u_axil_punta = a.u_axil_punta, U = a.U)
resultados(s) = (u_local = (u = s.ul[:, 1], v = s.ul[:, 2], phi = s.ul[:, 3]),
                 u_fisicos = (u_y = [f[1] for f in s.fis], u_z = [f[2] for f in s.fis]),
                 N_i = [e.N[1] for e in s.esf], N_j = [e.N[2] for e in s.esf],
                 V_i = [e.V[1] for e in s.esf], V_j = [e.V[2] for e in s.esf],
                 M_i = [e.M[1] for e in s.esf], M_j = [e.M[2] for e in s.esf],
                 R = (Y = s.r[s.gdl[1, 2]], M = s.r[s.gdl[1, 3]]),
                 U_h = dot(s.f, s.u) / 2)
destino = escribir_benchmark("b25", "Voladizo inclinado con peso propio y pesos verticales (B-25)";
    hipotesis = HIPOTESIS_B25,
    modelo = (sistema = "geometría y cargas en el sistema global físico (plano y–z), cálculo en el computacional 2D (ADR-012)",
              geometria = "nudos (y, z) = (s sen α, ∓s cos α), s = 0 … L: brazo derecho (β = α) e izquierdo (β = π − α), alejándose del eje",
              elementos = "$(d.n) elementos viga-pórtico de dentro afuera",
              carga = "peso propio q = ρgA (gravedad_local → cargas_nodales_equivalentes_viga2d) y pesos (0, −P, 0) en s = L/2 y s = L"),
    datos = d,
    unidades = (L = "m", alpha = "rad", beta = "rad", E = "Pa", A = "m²", I = "m⁴", P = "N", rho = "kg/m³",
                g = "m/s²", n = "elementos", q = "N/m", q_t = "N/m", q_a = "N/m",
                s = "m", u = "m", v = "m", phi = "rad", u_y = "m", u_z = "m",
                N = "N", V = "N", M = "N·m", N_i = "N", N_j = "N", V_i = "N", V_j = "N", M_i = "N·m", M_j = "N·m",
                N_empotramiento = "N", V_empotramiento = "N", M_empotramiento = "N·m",
                R = (Y = "N", M = "N·m"), delta_normal_punta = "m", giro_punta = "rad", u_axil_punta = "m",
                U = "J", U_h = "J"),
    analitica = (derecho = analitica(ad, sd), izquierdo = analitica(ai, si)),
    matricial = (derecho = resultados(sd), izquierdo = resultados(si)),
    comprobaciones = vcat(comprobar_b25(sd, ad; d...), comprobar_b25(si, ai; d...)),
    tolerancias = merge(tolerancias_b25(sd; d...), (amplificacion_esfuerzos = am,)),
    condicion = sd.diagnostico.condicion * am,
    generador = @__FILE__, raiz = RAIZ, fecha = FECHA,
    entradas = ["colector.jl", "benchmarks_distribuidas.jl", "benchmarks_porticos.jl"],
    extra = (clases_de_dato = (datos = "SIN: geometría, A, I y P del brazo de ADR-012 §4",
                               E = "NOR: 210 GPa, CTE DB SE-A 4.2 (D-07; especificación §5)",
                               rho = "NOR: 7850 kg/m³, CTE DB SE-A 4.2 (D-07; especificación §5)",
                               g = "HIP: 9,81 m/s², valor redondeado (la gravedad normal es 9,80665 m/s²)",
                               analitica = "NUM", matricial = "NUM"),
             aviso = "Datos de prueba: brazo sintético de ADR-012 §4 con la densidad normativa del acero; no son datos del colector."))
println("escrito ", relpath(destino, RAIZ))
