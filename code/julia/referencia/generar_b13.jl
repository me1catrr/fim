# Genera data/referencia/b13.json: B-13, brazo en voladizo reforzado con un
# tirante, resuelto con FIM.jl y contrastado con la solución analítica
# independiente (ADR-002).
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_b13.jl
#
# Este JSON es la única fuente de las cifras de B-13 en el libro (shortcode
# `num`) y en los tests de JavaScript. No se edita a mano. Si alguna
# comprobación falla, el script se detiene y no escribe nada.
#
# Ficha científica: planificacion/fichas/b13.md.

using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "b13_brazo_tirante.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "b13_brazo_tirante.jl"))

ana = AnaliticaB13.solucion(; DATOS_B13...)
sol = resolver_b13(; DATOS_B13...)
estatica = X -> AnaliticaB13.estatica(X; DATOS_B13...)
comprobaciones = comprobar_b13(sol, ana; estatica = estatica)
fallos = [c.nombre for c in comprobaciones if !c.cumple]
isempty(fallos) || error("B-13: comprobaciones no superadas: $(join(fallos, "; "))")

# Límite sin tirante (B-08), con el motor y con la analítica.
sol0 = resolver_b13(; DATOS_B13..., con_tirante = false)
datos0 = merge(DATOS_B13, (At = 0.0,))
ana0 = AnaliticaB13.solucion(; datos0...)
fallos0 = [c.nombre for c in comprobar_b13(sol0, ana0; estatica = X -> AnaliticaB13.estatica(X; datos0...)) if !c.cumple]
isempty(fallos0) || error("B-13 sin tirante: comprobaciones no superadas: $(join(fallos0, "; "))")

t = tolerancias_b13(sol)
t0 = tolerancias_b13(sol0)
P = DATOS_B13.P

# κ declarado para la reproducibilidad del JSON (no para la verificación):
# el mayor de todas las resoluciones guardadas, multiplicado por el factor de
# amplificación P/F de la cancelación F = P − X sen α en las magnitudes que
# el motor obtiene a partir de F: V, M(0) = M_A, M(L/2) y R_A,Y. La flecha y
# el giro de B salen directamente de la resolución y no sufren esa
# amplificación.
amplificacion = P / (P - ana.X * ana.sen_alfa)
condicion_reproducibilidad = max(t.condicion * amplificacion, t0.condicion)

documento = (
    benchmark = "B-13",
    titulo = "Brazo en voladizo reforzado con un tirante articulado en el extremo",
    derivacion = "planificacion/derivaciones/b13-brazo-tirante.md",
    ficha = "planificacion/fichas/b13.md",
    aviso = "Datos sintéticos de prueba (clase SIN, ADR-007): los de la verificación preliminar de la derivación; no son datos del colector.",
    clases_de_dato = (datos = "SIN", analitica = "NUM", matricial = "NUM"),
    hipotesis = [
        "pequeños desplazamientos",
        "material elástico lineal",
        "brazo de Euler–Bernoulli con deformación axil (sin deformación por cortante)",
        "tirante articulado en ambos extremos, solo a axil",
        "sin pandeo del brazo comprimido",
        "secciones constantes y sin cargas en los vanos",
    ],
    modelo = (
        sistema = "computacional 2D (ADR-012): X₂D = −z, Y₂D = y; en globales físicos z = −X₂D, y = Y₂D",
        nodos = (A = [0.0, 0.0], B = [DATOS_B13.L, 0.0], C = [0.0, DATOS_B13.h]),
        elementos = [
            (nombre = "brazo", tipo = "viga-pórtico 2D (rigidez_viga2d)", nodos = ["A", "B"]),
            (nombre = "tirante", tipo = "barra articulada 2D (rigidez_barra2d)", nodos = ["C", "B"]),
        ],
        gdl = "(u_X, u_Y, φ) por nodo; A = 1:3, B = 4:6, C = 7:9",
        gdl_prescritos = sort(sol.modelo.prescritos),
        gdl_libres = sol.diagnostico.libres,
        carga = "P hacia abajo en B (f[5] = -P)",
    ),
    unidades = (
        L = "m", h = "m", E = "Pa", A = "m²", I = "m⁴", Et = "Pa", At = "m²", P = "N",
        Lt = "m", sen_alfa = "1", cos_alfa = "1", f11 = "m/N", d1P = "m",
        X = "N", delta = "m", u_B = "m", phi_B = "rad",
        N_brazo = "N", V_brazo = "N", M_A = "N·m", M_centro = "N·m", N_tirante = "N",
        R_A = "N, N, N·m", R_C = "N", U = "J", energia = "J", trabajo = "J",
        k_brazo = "N/m", k_tirante = "N/m",
        derivados = (fraccion_carga_tirante = "1", delta_sin_tirante = "m",
                     delta_sin_tirante_matricial = "m", reduccion_flecha = "1",
                     k_brazo = "N/m", k_tirante = "N/m", delta_brazo_axil_rigido = "m"),
        tolerancias = (condicion_K_reducida_escalada = "1", rtol = "1",
                       atol_desplazamiento = "m", atol_axil = "m", atol_giro = "rad",
                       atol_fuerza = "N", atol_momento = "N·m", atol_energia = "J"),
        reproducibilidad = (condicion_declarada = "1", condicion_base = "1",
                            condicion_sin_tirante = "1", amplificacion_P_F = "1"),
        metadatos_condicion = "1 (adimensional)",
    ),
    datos = DATOS_B13,
    geometria = (Lt = ana.Lt, sen_alfa = ana.sen_alfa, cos_alfa = ana.cos_alfa),
    analitica = (
        f11 = ana.f11, d1P = ana.d1P, X = ana.X,
        delta = ana.delta, u_B = ana.u_B, phi_B = ana.phi_B,
        N_brazo = ana.N_brazo, V_brazo = ana.V_brazo, M_A = ana.M_A, N_tirante = ana.N_tirante,
        R_A = ana.R_A, R_C = ana.R_C,
        U = ana.U, trabajo = ana.trabajo,
    ),
    matricial = (
        X = sol.N_tirante,
        delta = -sol.v_B, u_B = sol.u_B, phi_B = sol.phi_B,
        N_brazo = sol.brazo.N[1], V_brazo = sol.brazo.V[1],
        M_A = sol.brazo.M[1], M_centro = sol.brazo.M[2],
        N_tirante = sol.N_tirante,
        R_A = sol.R_A, R_C = sol.R_C,
        energia = sol.energia, trabajo = sol.trabajo,
    ),
    derivados = (
        fraccion_carga_tirante = ana.X * ana.sen_alfa / P,
        delta_sin_tirante = ana.delta_sin_tirante,
        delta_sin_tirante_matricial = -sol0.v_B,
        reduccion_flecha = ana.delta_sin_tirante / ana.delta,
        k_brazo = ana.k_brazo,
        k_tirante = ana.k_tirante,
        delta_brazo_axil_rigido = ana.delta_brazo_axil_rigido,
    ),
    reproducibilidad = (
        condicion_declarada = condicion_reproducibilidad,
        condicion_base = t.condicion,
        condicion_sin_tirante = t0.condicion,
        amplificacion_P_F = amplificacion,
        magnitudes_amplificadas = ["V_brazo", "M_A", "M_centro", "R_A.Y"],
        nota = "metadatos.condicion = max(κ₂(K̃)·P/F, κ₂(K̃) sin tirante), con K̃ la rigidez reducida escalada por su diagonal y F = P − X sen α. Solo fija la tolerancia de reproducibilidad del JSON (rtol = 100·κ·eps en scripts/comprobar_referencias.jl); no es el número de condición de ninguna matriz ni la tolerancia de verificación, que es tolerancias.rtol.",
    ),
    tolerancias = (
        criterio = "|a − b| ≤ atol + rtol·|b| (b: referencia analítica)",
        condicion_K_reducida_escalada = t.condicion,
        rtol = t.rtol,
        atol_desplazamiento = t.atol_desplazamiento,
        atol_axil = t.atol_axil,
        atol_giro = t.atol_giro,
        atol_fuerza = t.atol_fuerza,
        atol_momento = t.atol_momento,
        atol_energia = t.atol_energia,
        justificacion = "rtol = 10·κ·eps + 50·eps, con κ el número de condición de la rigidez reducida escalada por su diagonal; atol = rtol × magnitud característica (δ_ref = PL³/(3EI) para la flecha, PL/(EA) para u_B, PL²/(3EI) para los giros, P, PL y P·δ_ref); equilibrio con la cota de residuo de una resolución estable hacia atrás (cota_residuo).",
    ),
    comprobaciones = [(nombre = c.nombre, categoria = c.categoria, cumple = c.cumple)
                      for c in comprobaciones],
    resumen_comprobaciones = (
        verificacion_independiente = count(c -> c.categoria == "verificacion_independiente", comprobaciones),
        consistencia_interna = count(c -> c.categoria == "consistencia_interna", comprobaciones),
        otras = count(c -> !(c.categoria in ("verificacion_independiente", "consistencia_interna")), comprobaciones),
        nota = "consistencia_interna: identidades que el motor cumple por construcción; no verifican el modelo",
    ),
)

destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "b13.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = condicion_reproducibilidad,
                              entradas = [joinpath(pkgdir(FIM), "analiticas", "b13_brazo_tirante.jl"),
                                          joinpath(pkgdir(FIM), "ejemplos", "b13_brazo_tirante.jl")])
println("escrito ", relpath(destino, RAIZ), " (", length(comprobaciones), " comprobaciones superadas)")
