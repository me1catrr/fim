# =============================================================================
# Genera el JSON de referencia de F00 (ADR-002): las cifras del capítulo y las
# respuestas de sus ejercicios salen de aquí, nunca se teclean a mano.
#
#   julia code/julia/f00/generar_f00.jl            # escribe el JSON
#   julia code/julia/f00/generar_f00.jl --comprobar # falla si el JSON difiere
#
# Salida provisional: chapters/f00-preparacion/referencia/f00.json (la línea F00
# solo escribe en su carpeta). Se propone moverla a data/referencia/f00.json y
# usar `escribir_referencia` de FIM.jl cuando el Núcleo publique N0.
#
# Escritor JSON mínimo con orden de claves fijo (reproducible byte a byte).
# Los resultados se redondean a 12 cifras significativas: el texto usa como
# mucho 4 y así el fichero no depende de diferencias de redondeo del último
# bit entre plataformas.
#
# Código original de FIM (MIT). Lo prueba code/julia/f00/test/runtests.jl.
# =============================================================================

include(joinpath(@__DIR__, "primer_ejercicio.jl"))
include(joinpath(@__DIR__, "diagnostico.jl"))

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const SALIDA = joinpath(RAIZ, "chapters", "f00-preparacion", "referencia", "f00.json")

r12(x) = round(Float64(x); sigdigits = 12)

# --- escritor JSON con orden fijo --------------------------------------------
escapar(s) = replace(String(s), "\\" => "\\\\", "\"" => "\\\"", "\n" => "\\n")

function json(io, x::AbstractVector{<:Pair}, nivel = 0)
    sangria = "  "^(nivel + 1)
    println(io, "{")
    for (i, (k, v)) in enumerate(x)
        print(io, sangria, "\"", escapar(k), "\": ")
        json(io, v, nivel + 1)
        println(io, i < length(x) ? "," : "")
    end
    print(io, "  "^nivel, "}")
end
json(io, x::AbstractString, nivel = 0) = print(io, "\"", escapar(x), "\"")
json(io, x::Integer, nivel = 0) = print(io, x)
function json(io, x::Real, nivel = 0)
    isfinite(x) || throw(ArgumentError("valor no finito en el JSON de referencia"))
    print(io, isinteger(x) && abs(x) < 1e15 ? string(Int(x)) : repr(Float64(x)))
end

# --- contenido ----------------------------------------------------------------
function referencia_f00()
    # Diagnóstico (SIN)
    Lm, Pm = 1.5, 4.0e3
    Nb, Ab, Lb, Eb = 20.0e3, 400e-6, 2.0, 200e9
    bf, hf, Mf = 0.050, 0.100, 2.0e3
    k1, k2, Fk = 2.0e6, 1.0e6, 3.0e3
    u = muelles_en_serie(k1, k2, Fk)
    # Recuperación (SIN)
    Lv, Pv = 3.0, 8.0e3
    σx, σy, τ = 80e6, 20e6, 40e6
    mohr = tensiones_principales_planas(σx, σy, τ)
    # Primer ejercicio (SIN)
    d = datos_primer_ejercicio()
    N = esfuerzos_nudo(d.C, [d.A, d.B], d.fuerza)
    α = atan(d.h, d.L)   # ángulo del tirante con la horizontal

    return [
        "metadatos" => [
            "capitulo" => "F00",
            "generador" => "code/julia/f00/generar_f00.jl",
            "unidades" => "Cálculo en SI (N, m, Pa). El sufijo de cada clave indica la unidad de presentación (kN, m, mm, mm2, MPa, GPa, kNm, kN_mm, grados).",
            "convenio" => "ADR-010: N > 0 a tracción; M > 0 si tracciona la fibra inferior; dM/dx = -V. Plano computacional 2D de ADR-012 (X horizontal, Y hacia arriba).",
            "clase_dato" => "SIN: todos los datos de entrada son parámetros sintéticos docentes.",
            "redondeo" => "Resultados redondeados a 12 cifras significativas.",
        ],
        "diagnostico" => [
            "mensula" => [
                "L_m" => Lm, "P_kN" => Pm / 1e3,
                "R_kN" => r12(Pm / 1e3),
                "M_empotramiento_kNm" => r12(momento_empotramiento_mensula(Lm, Pm) / 1e3),
            ],
            "barra" => [
                "N_kN" => Nb / 1e3, "A_mm2" => Ab * 1e6, "L_m" => Lb, "E_GPa" => Eb / 1e9,
                "sigma_MPa" => r12(tension_normal(Nb, Ab) / 1e6),
                "alargamiento_mm" => r12(alargamiento_barra(Nb, Lb, Eb, Ab) * 1e3),
            ],
            "flexion" => [
                "b_mm" => bf * 1e3, "h_mm" => hf * 1e3, "M_kNm" => Mf / 1e3,
                "sigma_max_MPa" => r12(tension_maxima_rectangular(Mf, bf, hf) / 1e6),
            ],
            "muelles" => [
                "k1_kN_mm" => k1 / 1e6, "k2_kN_mm" => k2 / 1e6, "F_kN" => Fk / 1e3,
                "u1_mm" => r12(u[1] * 1e3), "u2_mm" => r12(u[2] * 1e3),
                "u2_solo_k1_mm" => r12(Fk / k1 * 1e3), "u2_solo_k2_mm" => r12(Fk / k2 * 1e3),
            ],
        ],
        "recuperacion" => [
            "biapoyada" => [
                "L_m" => Lv, "P_kN" => Pv / 1e3,
                "M_max_kNm" => r12(momento_maximo_biapoyada(Lv, Pv) / 1e3),
                "M_PL2_kNm" => r12(Pv * Lv / 2 / 1e3),
            ],
            "mohr" => [
                "sigma_x_MPa" => σx / 1e6, "sigma_y_MPa" => σy / 1e6, "tau_xy_MPa" => τ / 1e6,
                "centro_MPa" => r12(mohr.centro / 1e6), "radio_MPa" => r12(mohr.radio / 1e6),
                "sigma_1_MPa" => r12(mohr.σ1 / 1e6), "sigma_2_MPa" => r12(mohr.σ2 / 1e6),
            ],
        ],
        "primer_ejercicio" => [
            "L_m" => d.L, "h_m" => d.h, "P_kN" => d.P / 1e3,
            "A2_mm2" => d.area_tirante * 1e6,
            "alfa_grados" => r12(rad2deg(α)),
            "N1_kN" => r12(N[1] / 1e3), "N2_kN" => r12(N[2] / 1e3),
            "sigma2_MPa" => r12(tension_normal(N[2], d.area_tirante) / 1e6),
        ],
    ]
end

texto_referencia() = sprint(io -> (json(io, referencia_f00()); println(io)))

function main(args)
    texto = texto_referencia()
    if "--comprobar" in args
        actual = isfile(SALIDA) ? read(SALIDA, String) : ""
        actual == texto || error("f00.json no coincide con lo que genera generar_f00.jl: regenéralo")
        println("f00.json reproducible: OK")
    else
        mkpath(dirname(SALIDA))
        write(SALIDA, texto)
        println("Escrito ", relpath(SALIDA, RAIZ))
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
