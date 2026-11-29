# Genera data/referencia/colector.json: geometría de la costilla transversal
# del colector docente con el valor base e_g = −0,30 m (HIP, aprobado por el
# profesor; especificación §3.2, PR #47), para F02 y E04 (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_colector.jl
#
# Contenido: para n_e = 1 … 4 apoyos de espejo por semiapertura, los nudos
# (propios, 2D con θ = 0 y físicos), la conectividad (radial y en cadena),
# el ancho tributario b_k (arco de reflector), los centroides exactos de las
# franjas y Δη_G de los espejos (modelo concentrado frente a franjas). Todo
# sale de `geometria_colector`; no se usa ningún dato de La Africana.

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-29"          # fecha declarada de esta versión del generador

const E_G = -0.30                   # m; HIP (valor base aprobado; especificación §3.2)
const N_E = 1:4

filas(M) = [collect(r) for r in eachrow(M)]

casos = map(N_E) do n
    G = geometria_colector(; e_g = E_G, n_e = n, topologia = :radial)
    Gc = geometria_colector(; e_g = E_G, n_e = n, topologia = :cadena)
    # Brazos radiales: longitud e inclinación (sobre la horizontal, θ = 0).
    brazos = [(nudo = k, L = hypot(G.nudos[k, 1], G.nudos[k, 2]),
               alfa = atan(G.nudos[k, 2], abs(G.nudos[k, 1]))) for k in 2:size(G.nudos, 1)]
    (n_e = n,
     nudos_propios = filas(G.propias), nudos_2d = filas(G.nudos), nudos_fisicos = filas(G.fisicas),
     topologia_radial = filas(G.topologia), topologia_cadena = filas(Gc.topologia),
     arco_tributario = G.arco_tributario, centroides_franja = filas(G.centroides_franja),
     delta_eta_franja = G.delta_eta_franja, delta_eta_G_espejos = G.delta_eta_G_espejos,
     brazos_radiales = (L = [b.L for b in brazos], alfa = [b.alfa for b in brazos]),
     foco_2d = collect(G.foco))
end
G1 = geometria_colector(; e_g = E_G, n_e = 1)

# Coherencia (las mismas propiedades que prueban los tests de N3).
comprobaciones = NamedTuple[]
for c in casos
    push!(comprobaciones, (nombre = "n_e = $(c.n_e): Σ b_k = arco total 2·s(W/2)",
                           cumple = isapprox(sum(c.arco_tributario), 2longitud_arco_parabola(G1.parametros.W / 2, G1.parametros.f);
                                             rtol = 10eps())))
    push!(comprobaciones, (nombre = "n_e = $(c.n_e): nudo 1 en el eje de seguimiento, (0, 0) en 2D",
                           cumple = c.nudos_2d[1] == [0.0, 0.0]))
    push!(comprobaciones, (nombre = "n_e = $(c.n_e): Δη_G > 0 (el centroide de cada franja queda por encima de su apoyo)",
                           cumple = c.delta_eta_G_espejos > 0 && all(>(0), c.delta_eta_franja)))
end
all(x -> x.cumple, comprobaciones) || error("colector: comprobaciones de coherencia no superadas")

datos = (
    titulo = "Geometría de la costilla transversal del colector docente (e_g = −0,30 m)",
    aviso = "Secuencia de modelos docentes idealizados; no es un cálculo industrial certificado ni reproduce planos constructivos no disponibles. Ningún valor se atribuye a La Africana.",
    clase_documento = "HIP: la más débil de sus entradas (e_g, n_e, posición de los apoyos, topología y nudo central son hipótesis docentes; W y f son DOC-OP y los resultados, NUM)",
    clases = merge(G1.clases, (resultados = "NUM (geometria_colector, FIM.jl)",
                               e_g = "HIP: valor base −0,30 m aprobado por el profesor (especificación §3.2; PR #47). El radio del tubo de torsión usado para justificarlo (0,20 m, SIN) no interviene en este JSON")),
    parametros = (W = G1.parametros.W, f = G1.parametros.f, phi_r = G1.parametros.phi_r, h_p = G1.parametros.h_p,
                  e_g = E_G, theta = 0.0, n_e = collect(N_E)),
    hipotesis = ["ejes propios (ξ, η) con origen en el vértice; eje de seguimiento en (0, e_g), detrás del vértice",
                 "apoyos de espejo en los centros de franja, ξ_k = (k − ½)·W/(2n_e), sobre la parábola",
                 "nudo central rígido en el eje del tubo de torsión",
                 "cargas de espejos concentradas en los apoyos: P_k = m_e g b_k s_c (m_e SIN, s_c HIP); con n_e pequeño, Δη_G no es despreciable",
                 "θ = 0 (apertura al cénit); para otro θ, r(θ) = R(θ)·(p − (0, e_g))"],
    convenios = (sistema_2d = "X₂D = −z, Y₂D = y (ADR-012); físicos (y, z) = (Y, −X)",
                 numeracion = "nudo 1: eje; 2 … n_e + 1: apoyos con ξ > 0 (de dentro afuera); n_e + 2 … 2n_e + 1: con ξ < 0",
                 conectividad = "base 1, sin columna de número de elemento; cada elemento va del nudo más cercano al eje al más alejado",
                 alfa = "inclinación del brazo radial sobre la horizontal con θ = 0"),
    unidades = (W = "m", f = "m", phi_r = "rad", h_p = "m", e_g = "m", theta = "rad",
                nudos_propios = "m (ξ, η)", nudos_2d = "m (X₂D, Y₂D)", nudos_fisicos = "m (y, z)",
                arco_tributario = "m", centroides_franja = "m (ξ̄, η̄)", delta_eta_franja = "m",
                delta_eta_G_espejos = "m", L = "m", alfa = "rad", foco_2d = "m"),
    casos = casos,
    comprobaciones = comprobaciones)

# condicion: cálculo en forma cerrada (sin sistemas lineales). La mayor
# amplificación del redondeo es la cancelación de Δη = η̄ − η: η/Δη ≲
# 1,3/0,0065 ≈ 2·10² (n_e = 4, la franja interior); 10³ la cubre con margen.
destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "colector.json"), datos;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ, condicion = 1e3)
println("escrito ", relpath(destino, RAIZ))
