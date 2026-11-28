# Genera data/referencia/f01.json: ÚNICA fuente de las cifras del capítulo F01
# (shortcode `num`, ejercicios con `fuente=`) y patrón con el que se contrasta el
# módulo JS assets/js/tensiones.js (assets/js/tensiones.test.js). ADR-002.
#
#   julia --project=code/julia/propuestas/f01 code/julia/referencia/generar_f01.jl
#
# No se edita a mano. Solo biblioteca estándar. Reproducible: sin fechas ni
# commit en la salida, así que regenerar sin cambios no produce diferencias.
#
# API: de momento, la propuesta TensionesF01 (code/julia/propuestas/f01). Tras
# la integración N1b se cambia `using TensionesF01` por `using FIM` y la ruta
# del proyecto; los nombres de las funciones no cambian.
#
# Clases de dato (ADR-007): NOR normativo, SIN sintético, HIP hipótesis,
# NUM resultado numérico. Ejes: (x, y, z) del punto material, declarados en
# cada caso; no son los ejes globales del colector (ADR-012).

using LinearAlgebra
using TensionesF01

const SALIDA = length(ARGS) >= 1 ? ARGS[1] :
               normpath(joinpath(@__DIR__, "..", "..", "..", "data", "referencia", "f01.json"))

# ---------- escritor JSON mínimo ----------
# Adaptado de resistencia@3b2d487, scripts/generar_referencia_e01.jl (MIT,
# © 2026 Rafael Castro Triguero). Lo sustituirá `escribir_referencia` de
# FIM.jl (hito N0) cuando esté integrado.
struct Obj
    pares::Vector{Pair{String,Any}}
end
obj(pares::Pair...) = Obj(collect(Pair{String,Any}, pares))

numjson(x::Integer) = string(x)
function numjson(x::AbstractFloat)
    isfinite(x) || error("valor no finito en la referencia: $x")
    x == 0 && return "0.0"             # evita «-0.0»
    return repr(Float64(x))
end

function json(io::IO, x, nivel = 0)
    sangria = "  "^nivel
    if x isa Obj
        println(io, "{")
        for (i, (k, v)) in enumerate(x.pares)
            print(io, sangria, "  ", repr(k), ": ")
            json(io, v, nivel + 1)
            println(io, i < length(x.pares) ? "," : "")
        end
        print(io, sangria, "}")
    elseif x isa AbstractMatrix
        print(io, "[")
        for i in 1:size(x, 1)
            json(io, collect(x[i, :]), nivel + 1)
            i < size(x, 1) && print(io, ", ")
        end
        print(io, "]")
    elseif x isa AbstractVector && all(e -> e isa Number, x)
        print(io, "[", join((numjson(e) for e in x), ", "), "]")
    elseif x isa AbstractVector
        println(io, "[")
        for (i, v) in enumerate(x)
            print(io, sangria, "  ")
            json(io, v, nivel + 1)
            println(io, i < length(x) ? "," : "")
        end
        print(io, sangria, "]")
    elseif x isa Bool
        print(io, x)
    elseif x isa Number
        print(io, numjson(x))
    elseif x isa AbstractString
        print(io, repr(String(x)))
    else
        error("tipo no admitido en JSON: $(typeof(x))")
    end
end

# Factores de presentación (el JSON guarda SI y, aparte, las cifras que se leen).
const MPa = 1e6
const GPa = 1e9
const MICRO = 1e-6             # 1 με = 1e-6

# =====================================================================
# E01 · Material (especificación del colector §5; CTE DB SE-A tabla 4.1)
# =====================================================================
#region e01_material
E  = 210e9        # Pa       módulo de elasticidad (NOR)
ν  = 0.3          # —        coeficiente de Poisson (NOR)
G_cte = 81e9      # Pa       módulo de cortante tabulado (NOR, redondeado)
fy = 275e6        # Pa       límite elástico S275, t ≤ 16 mm (NOR)

λ, μ = constantes_lame(E, ν)           # constantes de Lamé
K    = modulo_volumetrico(E, ν)        # módulo de compresibilidad
D_tp = matriz_constitutiva(:tension_plana, E, ν)
D_dp = matriz_constitutiva(:deformacion_plana, E, ν)
#endregion
G = μ
D_3d = matriz_constitutiva(:tridimensional, E, ν)

# =====================================================================
# Hooke 1D → 3D: barra a tracción (SIN), test diagnóstico y ficha de Hooke
# =====================================================================
σ_barra = 100e6                                     # Pa (SIN)
ε_barra = deformacion_desde_tension([σ_barra 0 0; 0 0 0; 0 0 0], E, ν)

# =====================================================================
# Problema resuelto 1 · Del campo de desplazamientos a las tensiones (SIN)
# u_x = a x + b y,  u_y = c x + d y  (campo homogéneo en el plano x–y)
# =====================================================================
#region pr1_cinematica
a, b, c, d = 4.0e-4, 3.0e-4, -1.0e-4, -0.5e-4     # coeficientes del campo (SIN)
H = [a b 0; c d 0; 0 0 0]                          # H[i,j] = ∂uᵢ/∂xⱼ
ε1 = tensor_deformaciones(H)                       # parte simétrica
ω1 = tensor_giro(H)                                # giro rígido local
estado1 = tensor_estado_plano(:tension_plana, [ε1[1, 1], ε1[2, 2], 2ε1[1, 2]], E, ν)
W1 = densidad_energia(estado1.sigma, estado1.eps)  # J/m³
#endregion
σ1 = estado1.sigma
# Error esperado (diagnóstico): τ = G·εxy en lugar de G·γxy.
τ1_mal = G * ε1[1, 2]
# Error esperado: suponer deformación plana en una chapa con caras libres.
σ1_dp = tensor_estado_plano(:deformacion_plana, [ε1[1, 1], ε1[2, 2], 2ε1[1, 2]], E, ν).sigma

# =====================================================================
# E01 · Roseta en el alma del brazo (SIN). Ejes de la galga: x̄ a lo largo
# del brazo y ȳ perpendicular, en la cara libre del alma (tensión plana, HIP)
# =====================================================================
#region e01_roseta
ε_a, ε_b, ε_c = 500e-6, 300e-6, -200e-6    # galgas a 0°, 45° y 90° de x̄ (SIN)
r = deformaciones_roseta_rectangular(ε_a, ε_b, ε_c)
estado = tensor_estado_plano(:tension_plana, [r.eps_x, r.eps_y, r.gamma_xy], E, ν)
p = principales(estado.sigma)               # σ₁ ≥ σ₂ ≥ σ₃ (incluye σz = 0)
τmax = tau_max(p.valores)
W = densidad_energia(estado.sigma, estado.eps)
#endregion
σe = estado.sigma
mohr = circulos_mohr(p.valores)
# Círculo del plano x̄–ȳ (el que se dibuja en 2D)
c_plano = (σe[1, 1] + σe[2, 2]) / 2
R_plano = sqrt(((σe[1, 1] - σe[2, 2]) / 2)^2 + σe[1, 2]^2)
# Dirección principal en el plano: tan 2θp = 2τ/(σx − σy), θp medido desde x̄
θp = atan(2σe[1, 2], σe[1, 1] - σe[2, 2]) / 2
# Contraste: la dirección del mayor valor principal en el plano forma θp con x̄
v1 = p.vectores[:, 1]
@assert abs(abs(dot(v1, [cos(θp), sin(θp), 0])) - 1) < 1e-10
@assert abs(p.valores[1] - (c_plano + R_plano)) <= 1e-9 * MPa
# El mismo punto en deformación plana (para el interactivo P01)
estado_dp = tensor_estado_plano(:deformacion_plana, [r.eps_x, r.eps_y, r.gamma_xy], E, ν)
p_dp = principales(estado_dp.sigma)

# =====================================================================
# P01 · Caso de la predicción: biaxial igual εx = εy = ε0, γ = 0 (SIN)
# =====================================================================
ε0 = 500e-6
pred_tp = tensor_estado_plano(:tension_plana, [ε0, ε0, 0.0], E, ν)
pred_dp = tensor_estado_plano(:deformacion_plana, [ε0, ε0, 0.0], E, ν)
λ_tp = principales(pred_tp.sigma).valores
λ_dp = principales(pred_dp.sigma).valores

# ---------- comprobaciones antes de escribir (independientes) ----------
# Equilibrio constitutivo: σ = D ε en el plano, a mano para la roseta.
c_tp = E / (1 - ν^2)
@assert isapprox(σe[1, 1], c_tp * (r.eps_x + ν * r.eps_y); rtol = 1e-12)
@assert isapprox(σe[1, 2], G * r.gamma_xy; rtol = 1e-12)
@assert W > 0 && W1 > 0
@assert p.valores[1] < fy                    # régimen elástico coherente con la hipótesis


ref = obj(
    "meta" => obj(
        "capitulo" => "F01",
        "generador" => "code/julia/referencia/generar_f01.jl",
        "api" => "TensionesF01 0.1.0 (propuesta F01; pasa a FIM.jl en el hito N1b)",
        "julia" => string(VERSION),
        "unidades" => "SI en las claves sin sufijo (Pa, m, adimensional, J/m³); sufijos de presentación: _GPa, _MPa, _me (microdeformaciones, 1e-6), _urad (1e-6 rad), _pct, _deg",
        "convenio" => "Tracción positiva; σ[i,j] componente j sobre el plano de normal i (ADR-010). γ ingenieril = 2 εij. Voigt [xx, yy, zz, xy, xz, yz]. Principales λ1 ≥ λ2 ≥ λ3. Ejes del punto material declarados en cada caso (ADR-012).",
        "estado" => "borrador-ia",
    ),
    "material" => obj(
        "clase" => "NOR",
        "fuente" => "Especificación del colector §5; CTE DB SE-A, tabla 4.1 (D-07)",
        "E" => E, "nu" => ν, "G_cte" => G_cte, "fy" => fy,
        "E_GPa" => E / GPa, "G_cte_GPa" => G_cte / GPa, "fy_MPa" => fy / MPa,
        "G_GPa" => G / GPa,
        "G_dif_pct" => 100 * (G_cte - G) / G,
        "lambda_GPa" => λ / GPa, "mu_GPa" => μ / GPa, "K_GPa" => K / GPa,
        "D_tension_plana" => D_tp, "D_deformacion_plana" => D_dp, "D_tridimensional" => D_3d,
        "D_tp_11_GPa" => D_tp[1, 1] / GPa, "D_tp_12_GPa" => D_tp[1, 2] / GPa,
        "D_tp_33_GPa" => D_tp[3, 3] / GPa,
        "D_dp_11_GPa" => D_dp[1, 1] / GPa, "D_dp_12_GPa" => D_dp[1, 2] / GPa,
        "D_dp_33_GPa" => D_dp[3, 3] / GPa,
        "cociente_dp_tp_11" => D_dp[1, 1] / D_tp[1, 1],
    ),
    "barra" => obj(
        "clase" => "SIN",
        "sigma_MPa" => σ_barra / MPa,
        "eps_x" => ε_barra[1, 1], "eps_y" => ε_barra[2, 2],
        "eps_x_me" => ε_barra[1, 1] / MICRO, "eps_y_me" => ε_barra[2, 2] / MICRO,
        "deformacion_volumetrica_me" => deformacion_volumetrica(ε_barra) / MICRO,
    ),
    "pr1" => obj(
        "clase" => "SIN",
        "a_me" => a / MICRO, "b_me" => b / MICRO, "c_me" => c / MICRO, "d_me" => d / MICRO,
        "H" => H, "eps" => ε1, "omega" => ω1,
        "eps_x_me" => ε1[1, 1] / MICRO, "eps_y_me" => ε1[2, 2] / MICRO,
        "eps_xy_me" => ε1[1, 2] / MICRO, "gamma_xy_me" => 2ε1[1, 2] / MICRO,
        "omega_z_urad" => ω1[2, 1] / MICRO,
        "eps_z_me" => estado1.eps[3, 3] / MICRO,
        "sigma" => σ1,
        "sigma_x_MPa" => σ1[1, 1] / MPa, "sigma_y_MPa" => σ1[2, 2] / MPa,
        "tau_xy_MPa" => σ1[1, 2] / MPa,
        "tau_xy_mal_MPa" => τ1_mal / MPa,
        "sigma_x_dp_MPa" => σ1_dp[1, 1] / MPa,
        "W" => W1,
    ),
    "e01" => obj(
        "clase_datos" => "SIN (deformaciones medidas ficticias); material NOR; tensión plana HIP",
        "eps_a_me" => ε_a / MICRO, "eps_b_me" => ε_b / MICRO, "eps_c_me" => ε_c / MICRO,
        "eps_x_me" => r.eps_x / MICRO, "eps_y_me" => r.eps_y / MICRO,
        "gamma_xy_me" => r.gamma_xy / MICRO, "eps_z_me" => estado.eps[3, 3] / MICRO,
        "sigma" => σe,
        "sigma_x_MPa" => σe[1, 1] / MPa, "sigma_y_MPa" => σe[2, 2] / MPa,
        "tau_xy_MPa" => σe[1, 2] / MPa,
        "principales_MPa" => p.valores ./ MPa,
        "s1_MPa" => p.valores[1] / MPa, "s2_MPa" => p.valores[2] / MPa,
        "s3_MPa" => p.valores[3] / MPa,
        "centro_plano_MPa" => c_plano / MPa, "radio_plano_MPa" => R_plano / MPa,
        "theta_p_deg" => rad2deg(θp),
        "tau_max_MPa" => τmax / MPa,
        "c13_MPa" => mohr.c13 / MPa, "r13_MPa" => mohr.r13 / MPa,
        "r12_MPa" => mohr.r12 / MPa, "r23_MPa" => mohr.r23 / MPa,
        "s1_sobre_fy_pct" => 100 * p.valores[1] / fy,
        "W" => W,
        "dp_sigma_z_MPa" => estado_dp.sigma[3, 3] / MPa,
        "dp_principales_MPa" => p_dp.valores ./ MPa,
        "dp_tau_max_MPa" => tau_max(p_dp.valores) / MPa,
        "tau_xy_mal_MPa" => G * r.gamma_xy / 2 / MPa,
    ),
    "p01" => obj(
        "clase" => "SIN",
        "eps0_me" => ε0 / MICRO,
        "tp_sigma_x_MPa" => pred_tp.sigma[1, 1] / MPa,
        "tp_principales_MPa" => λ_tp ./ MPa,
        "tp_tau_max_MPa" => tau_max(λ_tp) / MPa,
        "tp_eps_z_me" => pred_tp.eps[3, 3] / MICRO,
        "dp_sigma_x_MPa" => pred_dp.sigma[1, 1] / MPa,
        "dp_sigma_z_MPa" => pred_dp.sigma[3, 3] / MPa,
        "dp_principales_MPa" => λ_dp ./ MPa,
        "dp_tau_max_MPa" => tau_max(λ_dp) / MPa,
    ),
)

mkpath(dirname(SALIDA))
open(SALIDA, "w") do io
    json(io, ref)
    println(io)
end
println("Escrito ", SALIDA)
