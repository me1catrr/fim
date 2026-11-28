# Genera data/referencia/f01.json: ÚNICA fuente de las cifras del capítulo F01
# (shortcode `num`, ejercicios con `fuente=`) y patrón con el que se contrasta el
# módulo JS assets/js/tensiones.js (assets/js/tensiones.test.js). ADR-002.
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_f01.jl
#
# No se edita a mano. Si alguna comprobación falla, el script se detiene y no
# escribe nada. La CI lo vuelve a ejecutar y exige el mismo JSON
# (code/julia/FIM.jl/scripts/comprobar_referencias.jl).
#
# Clases de dato (ADR-007): NOR normativo, SIN sintético, HIP hipótesis,
# NUM resultado numérico. Ejes: (x, y, z) del punto material, declarados en
# cada caso; no son los ejes globales del colector (ADR-012).

using LinearAlgebra
using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

# Factores de presentación (el JSON guarda SI y, aparte, las cifras que se leen).
const MPa = 1e6
const GPa = 1e9
const MICRO = 1e-6             # 1 με = 1e-6

# Los valores principales nulos por construcción (σz = 0 en tensión plana) se
# guardan como 0.0 exacto: un residuo de redondeo (≈ 1e-15 relativo) cambiaría
# entre plataformas y un escalar nulo no admite comparación relativa en la CI.
anular_residuos(λ) = [abs(x) <= 1e-12 * maximum(abs, λ) ? 0.0 : x for x in λ]

# =====================================================================
# E01 · Material (especificación del colector §5; CTE DB SE-A tabla 4.1)
# =====================================================================
#region e01_material
E  = 210e9        # Pa       módulo de elasticidad (NOR)
ν  = 0.3          # —        coeficiente de Poisson (NOR)
G_cte = 81e9      # Pa       módulo de cortante tabulado (NOR, redondeado)
ρ  = 7850.0       # kg/m³    densidad (NOR)
α  = 1.2e-5       # 1/K      coeficiente de dilatación térmica (NOR)
fy = 275e6        # Pa       límite elástico S275, t ≤ 16 mm (NOR; elegir S275 es HIP)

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
a, b, c, d = 4.0e-4, 3.0e-4, -1.0e-4, -0.6e-4     # coeficientes del campo (SIN)
H = [a b 0; c d 0; 0 0 0]                          # H[i,j] = ∂uᵢ/∂xⱼ
ε1 = tensor_deformaciones(H)                       # parte simétrica
ω1 = tensor_giro(H)                                # giro rígido local
estado1 = tensor_estado_plano(:tension_plana, [ε1[1, 1], ε1[2, 2], 2ε1[1, 2]], E, ν)
W1 = densidad_energia(estado1.sigma, estado1.eps)  # J/m³
#endregion
σ1 = estado1.sigma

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
σ_tresca = p.valores[1] - p.valores[3]      # tensión equivalente de Tresca (Bloque II)
W = densidad_energia(estado.sigma, estado.eps)
#endregion
σe = estado.sigma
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
λ_tp = anular_residuos(principales(pred_tp.sigma).valores)
λ_dp = anular_residuos(principales(pred_dp.sigma).valores)

# ---------- comprobaciones antes de escribir (independientes) ----------
# Equilibrio constitutivo: σ = D ε en el plano, a mano para la roseta.
c_tp = E / (1 - ν^2)
@assert isapprox(σe[1, 1], c_tp * (r.eps_x + ν * r.eps_y); rtol = 1e-12)
@assert isapprox(σe[1, 2], G * r.gamma_xy; rtol = 1e-12)
@assert W > 0 && W1 > 0
@assert σ_tresca < fy                       # régimen elástico coherente con la hipótesis


documento = (
    capitulo = "F01",
    clases_de_dato = "ADR-007: NOR normativo, HIP hipótesis docente, SIN sintético, NUM resultado numérico",
    presentacion = "Claves sin sufijo en SI (Pa, m, adimensional, J/m³, kg/m³, 1/K); sufijos de presentación: _GPa, _MPa, _me (microdeformaciones, 1e-6), _urad (1e-6 rad), _pct, _micro (1e-6)",
    material = (
        clase = "NOR (E, ν, G_cte, ρ, α, fy); HIP (elección de S275); NUM (valores derivados)",
        fuente = "Especificación del colector §5; CTE DB SE-A: apartado 4.2 (E, G, ν, α, ρ) y tabla 4.1 (fy) (D-07)",
        E = E, nu = ν, G_cte = G_cte, rho = ρ, alpha = α, fy = fy,
        E_GPa = E / GPa, G_cte_GPa = G_cte / GPa, fy_MPa = fy / MPa,
        alpha_micro = α / MICRO,
        G_GPa = G / GPa,
        G_dif_pct = 100 * (G_cte - G) / G,
        lambda_GPa = λ / GPa, mu_GPa = μ / GPa, K_GPa = K / GPa,
        D_tension_plana = D_tp, D_deformacion_plana = D_dp, D_tridimensional = D_3d,
        D_tp_11_GPa = D_tp[1, 1] / GPa, D_tp_12_GPa = D_tp[1, 2] / GPa,
        D_tp_33_GPa = D_tp[3, 3] / GPa,
        D_dp_11_GPa = D_dp[1, 1] / GPa, D_dp_12_GPa = D_dp[1, 2] / GPa,
        D_dp_33_GPa = D_dp[3, 3] / GPa,
        cociente_dp_tp_11 = D_dp[1, 1] / D_tp[1, 1],
        exceso_dp_tp_11_pct = 100 * (D_dp[1, 1] / D_tp[1, 1] - 1),
    ),
    barra = (
        clase = "SIN",
        sigma_MPa = σ_barra / MPa,
        eps_x_me = ε_barra[1, 1] / MICRO, eps_y_me = ε_barra[2, 2] / MICRO,
        deformacion_volumetrica_me = deformacion_volumetrica(ε_barra) / MICRO,
    ),
    pr1 = (
        clase = "SIN",
        a_me = a / MICRO, b_me = b / MICRO, c_me = c / MICRO, d_me = d / MICRO,
        H = H, eps = estado1.eps, omega = ω1,
        eps_x_me = ε1[1, 1] / MICRO, eps_y_me = ε1[2, 2] / MICRO,
        gamma_xy_me = 2ε1[1, 2] / MICRO,
        omega_z_urad = ω1[2, 1] / MICRO,
        eps_z_me = estado1.eps[3, 3] / MICRO,
        sigma = σ1,
        sigma_x_MPa = σ1[1, 1] / MPa, sigma_y_MPa = σ1[2, 2] / MPa,
        tau_xy_MPa = σ1[1, 2] / MPa,
        W = W1,
    ),
    e01 = (
        clase = "SIN (lecturas ficticias); material NOR; tensión plana HIP",
        eps_a_me = ε_a / MICRO, eps_b_me = ε_b / MICRO, eps_c_me = ε_c / MICRO,
        eps_x_me = r.eps_x / MICRO, eps_y_me = r.eps_y / MICRO,
        gamma_xy_me = r.gamma_xy / MICRO, eps_z_me = estado.eps[3, 3] / MICRO,
        sigma = σe,
        sigma_x_MPa = σe[1, 1] / MPa, sigma_y_MPa = σe[2, 2] / MPa,
        tau_xy_MPa = σe[1, 2] / MPa,
        principales_MPa = anular_residuos(p.valores) ./ MPa,
        s1_MPa = p.valores[1] / MPa, s2_MPa = anular_residuos(p.valores)[2] / MPa,
        s3_MPa = p.valores[3] / MPa,
        centro_plano_MPa = c_plano / MPa, radio_plano_MPa = R_plano / MPa,
        theta_p_deg = rad2deg(θp),
        tau_max_MPa = τmax / MPa,
        tresca_MPa = σ_tresca / MPa,
        tresca_sobre_fy_pct = 100 * σ_tresca / fy,
        W = W,
        dp_sigma_z_MPa = estado_dp.sigma[3, 3] / MPa,
        dp_principales_MPa = p_dp.valores ./ MPa,
    ),
    p01 = (
        clase = "SIN",
        eps0_me = ε0 / MICRO,
        tp_sigma_x_MPa = pred_tp.sigma[1, 1] / MPa,
        tp_principales_MPa = λ_tp ./ MPa,
        tp_tau_max_MPa = tau_max(λ_tp) / MPa,
        tp_eps_z_me = pred_tp.eps[3, 3] / MICRO,
        dp_sigma_z_MPa = pred_dp.sigma[3, 3] / MPa,
        dp_principales_MPa = λ_dp ./ MPa,
        dp_tau_max_MPa = tau_max(λ_dp) / MPa,
    ),
)

# κ = 1: no se resuelve ningún sistema lineal; los valores principales de un
# tensor simétrico están bien condicionados (perturbación ≤ ‖δσ‖).
destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "f01.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = 1.0)
println("escrito ", relpath(destino, RAIZ))
