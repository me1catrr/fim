# Genera data/referencia/f00.json: ÚNICA fuente de las cifras del capítulo F00
# (shortcode `num`, ejercicios con `fuente=`). ADR-002.
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_f00.jl
#
# No se edita a mano. La CI lo vuelve a ejecutar y exige el mismo JSON
# (code/julia/FIM.jl/scripts/comprobar_referencias.jl).
#
# Las funciones de cálculo son las del capítulo (code/julia/f00/), que el
# alumnado escribe sin FIM.jl en su primer programa; aquí solo se usan para
# generar los valores, y se declaran como `entradas` para que sus huellas
# queden en los metadatos. Las prueba code/julia/f00/test/runtests.jl.
#
# Clases de dato (ADR-007): SIN en todos los datos de entrada (incluido
# E = 200 GPa); los resultados son NUM. Convenio ADR-010; plano
# computacional 2D de ADR-012 (X hacia la derecha, Y hacia arriba).

using LinearAlgebra
using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador
const DIR_F00 = joinpath(RAIZ, "code", "julia", "f00")
const ENTRADAS = [joinpath(DIR_F00, "primer_ejercicio.jl"), joinpath(DIR_F00, "diagnostico.jl")]
foreach(include, ENTRADAS)

# Factores de presentación (el sufijo de cada clave indica la unidad).
const kN = 1e3
const MPa = 1e6
const GPa = 1e9
const mm = 1e-3
const mm2 = 1e-6

# Los datos de entrada se repiten en el JSON en unidades de presentación. La
# conversión desde SI puede dejar un error de representación (400e-6/1e-6 =
# 400.00000000000006); como son datos exactos por definición, se redondean a
# 12 cifras significativas. Los resultados NO se redondean.
dato(x) = round(Float64(x); sigdigits = 12)

# --- Diagnóstico (SIN) --------------------------------------------------------
Lm, Pm = 1.5, 4.0e3                       # ménsula: m, N
Nb, Ab, Lb, Eb = 20.0e3, 400e-6, 2.0, 200e9 # barra: N, m², m, Pa
bf, hf, Mf = 0.050, 0.100, 2.0e3          # sección rectangular: m, m, N·m
k1, k2, Fk = 2.0e6, 1.0e6, 3.0e3          # muelles: N/m, N/m, N
u = muelles_en_serie(k1, k2, Fk)
K_muelles = [k1+k2 -k2; -k2 k2]

# --- Recuperación (SIN) -------------------------------------------------------
Lv, Pv = 3.0, 8.0e3                       # biapoyada: m, N
σx, σy, τ = 80e6, 20e6, 40e6              # tensión plana: Pa
mohr = tensiones_principales_planas(σx, σy, τ)

# --- Primer ejercicio (SIN) ---------------------------------------------------
d = datos_primer_ejercicio()
N = esfuerzos_nudo(d.C, [d.A, d.B], d.fuerza)
A_nudo = matriz_equilibrio_nudo(d.C, [d.A, d.B])
α = atan(d.h, d.L)                        # ángulo del tirante con la horizontal

# Comprobaciones antes de escribir (si fallan, no se escribe nada).
@assert norm(A_nudo * N .+ d.fuerza) ≤ 1e3 * eps() * d.P
@assert isapprox(N[2], d.P / sin(α); rtol = 1e3 * eps()) && N[2] > 0
@assert isapprox(N[1], -d.P / tan(α); rtol = 1e3 * eps()) && N[1] < 0
@assert isapprox(u[2], Fk * (1 / k1 + 1 / k2); rtol = 1e3 * eps())

documento = (
    descripcion = (
        capitulo = "F00",
        unidades = "Cálculo en SI (N, m, Pa). El sufijo de cada clave indica la unidad de presentación (kN, m, mm, mm2, MPa, GPa, kNm, kN_mm, grados).",
        convenio = "ADR-010: N > 0 a tracción; M > 0 si tracciona la fibra inferior; dM/dx = -V. Plano computacional 2D de ADR-012 (X hacia la derecha, Y hacia arriba).",
        clase_dato = "SIN: todos los datos de entrada son parámetros sintéticos docentes (incluido E = 200 GPa); los resultados son NUM.",
    ),
    diagnostico = (
        mensula = (
            L_m = dato(Lm), P_kN = dato(Pm / kN),
            R_kN = Pm / kN,
            M_empotramiento_kNm = momento_empotramiento_mensula(Lm, Pm) / kN,
        ),
        barra = (
            N_kN = dato(Nb / kN), A_mm2 = dato(Ab / mm2), L_m = dato(Lb), E_GPa = dato(Eb / GPa),
            sigma_MPa = tension_normal(Nb, Ab) / MPa,
            alargamiento_mm = alargamiento_barra(Nb, Lb, Eb, Ab) / mm,
        ),
        flexion = (
            b_mm = dato(bf / mm), h_mm = dato(hf / mm), M_kNm = dato(Mf / kN),
            sigma_max_MPa = tension_maxima_rectangular(Mf, bf, hf) / MPa,
        ),
        muelles = (
            k1_kN_mm = dato(k1 / (kN / mm)), k2_kN_mm = dato(k2 / (kN / mm)), F_kN = dato(Fk / kN),
            u1_mm = u[1] / mm, u2_mm = u[2] / mm,
            F_sobre_k1_mm = Fk / k1 / mm, F_sobre_k2_mm = Fk / k2 / mm,   # errores esperados del diagnóstico
        ),
    ),
    recuperacion = (
        biapoyada = (
            L_m = dato(Lv), P_kN = dato(Pv / kN),
            M_max_kNm = momento_maximo_biapoyada(Lv, Pv) / kN,
            M_PL8_kNm = Pv * Lv / 8 / kN,          # error esperado: fórmula de carga repartida
        ),
        mohr = (
            sigma_x_MPa = dato(σx / MPa), sigma_y_MPa = dato(σy / MPa), tau_xy_MPa = dato(τ / MPa),
            centro_MPa = mohr.centro / MPa, radio_MPa = mohr.radio / MPa,
            sigma_1_MPa = mohr.σ1 / MPa, sigma_2_MPa = mohr.σ2 / MPa,
        ),
    ),
    primer_ejercicio = (
        L_m = dato(d.L), h_m = dato(d.h), P_kN = dato(d.P / kN),
        A2_mm2 = dato(d.area_tirante / mm2),
        alfa_grados = rad2deg(α),
        N1_kN = N[1] / kN, N2_kN = N[2] / kN,
        N2_con_cos_kN = d.P / cos(α) / kN,     # error esperado: componente horizontal en lugar de vertical
        sigma2_MPa = tension_normal(N[2], d.area_tirante) / MPa,
    ),
)

# κ: el sistema peor condicionado es el de los muelles (cond₂ ≈ 5,8); el del
# nudo tiene cond₂ = 3. Se declara el mayor, redondeado hacia arriba.
κ = ceil(max(cond(K_muelles), cond(A_nudo)))
destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "f00.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = κ, entradas = ENTRADAS)
println("escrito ", relpath(destino, RAIZ))
