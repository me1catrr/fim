# Genera data/referencia/f03.json: ÚNICA fuente de las cifras del capítulo F03
# (shortcode `num`, ejercicios con `fuente=`) y patrón con el que se contrasta
# el módulo JS del interactivo (assets/js/f03-reparto.js, probado por
# assets/js/f03-reparto.test.js). ADR-002.
#
#   julia --project=code/julia/FIM.jl code/julia/referencia/generar_f03.jl
#
# El método de flexibilidad se programa aquí de forma explícita, con funciones
# pequeñas como las que escribe el alumnado (fórmulas de flecha de la
# estructura base, coeficientes f_ij, compatibilidad F·X = −δ₀). Cada resultado
# se contrasta con el motor de rigidez de FIM.jl (método directo de rigidez),
# que no usa ninguna de estas fórmulas, y con los JSON de los benchmarks B-11 y
# B-13. Si alguna comprobación falla, el script se detiene y no escribe nada.
#
# Clases de dato (ADR-007): SIN (datos sintéticos de los benchmarks; no son
# datos del colector), HIP (hipótesis), NUM (resultados numéricos).
# Sistema: computacional 2D de ADR-012 (X₂D = −z, Y₂D = y); signos de ADR-010.

using LinearAlgebra
using FIM

const RAIZ = normpath(joinpath(@__DIR__, "..", "..", ".."))
const FECHA = "2026-11-28"          # fecha declarada de esta versión del generador

include(joinpath(pkgdir(FIM), "analiticas", "b13_brazo_tirante.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "b13_brazo_tirante.jl"))

cerca(a, b; rtol = 1e-10, atol = 0.0) = abs(a - b) <= atol + rtol * abs(b)
condiciones = Float64[]             # κ de cada resolución con el motor

# =====================================================================
# Fórmulas de la estructura base (ERM-I, F02): flechas positivas en el
# sentido de la carga. Son las «tablas» que usa el método de flexibilidad.
# =====================================================================
#region formulas_base
# Voladizo de longitud L, empotrado en x = 0: flecha en el extremo libre.
flecha_voladizo_puntual(P, L, EI) = P * L^3 / (3EI)       # carga P en el extremo
flecha_voladizo_uniforme(q, L, EI) = q * L^4 / (8EI)      # carga q en toda la luz

# Viga biapoyada de luz l: flecha en x debida a una carga P en x = a.
function flecha_biapoyada_puntual(x, a, P, l, EI)
    b = l - a
    x <= a ? P * b * x * (l^2 - b^2 - x^2) / (6EI * l) :
             P * a * (l - x) * (2l * x - x^2 - a^2) / (6EI * l)
end
# Viga biapoyada de luz l con carga uniforme q: flecha en x.
flecha_biapoyada_uniforme(x, q, l, EI) = q * x * (l^3 - 2l * x^2 + x^3) / (24EI)
#endregion

# =====================================================================
# Problema resuelto 1 · B-11: viga empotrada–apoyada con carga uniforme w
# Estructura base: voladizo (se libera el apoyo B). Redundante: R_B = X ↑.
# =====================================================================
#region pr1_flexibilidad
L1, w, E, I, A = 2.0, 10e3, 210e9, 4e-6, 2e-3    # m, N/m, Pa, m⁴, m²  (SIN, = B-11)
EI = E * I
f11 = flecha_voladizo_puntual(1.0, L1, EI)       # flecha ↑ en B por X = 1 ↑      [m/N]
d10 = -flecha_voladizo_uniforme(w, L1, EI)       # flecha ↑ en B por w (baja: < 0) [m]
X1 = -d10 / f11                                  # compatibilidad: f11·X + d10 = 0  [N]
# Esfuerzos por superposición, M = M₀ + X·m₁ (x desde el empotramiento):
M0(x) = -w * (L1 - x)^2 / 2                      # voladizo con w  (tracciona arriba)
m1(x) = L1 - x                                   # voladizo con X = 1 ↑ en B
M(x) = M0(x) + X1 * m1(x)
#endregion
M_A1 = M(0.0)
x_max1 = L1 - X1 / w                             # V = 0 ⇔ dM/dx = 0
M_max1 = M(x_max1)
R_A1 = w * L1 - X1
# Método de equilibrio (rigidez) para el mismo problema: incógnita φ_B.
#region pr1_rigidez
k_BB = 4EI / L1                                   # momento en B por φ_B = 1 (A empotrado)
m_emp = w * L1^2 / 12                             # momento de empotramiento perfecto
phi_B1 = m_emp / k_BB                             # equilibrio de momentos en B
M_A1_rigidez = -(m_emp + 2EI / L1 * phi_B1)       # flector en A (tracciona arriba)
#endregion
@assert cerca(X1, 3w * L1 / 8)
@assert cerca(M_A1, -w * L1^2 / 8)
@assert cerca(M_max1, 9w * L1^2 / 128)
@assert cerca(phi_B1, w * L1^3 / (48EI))
@assert cerca(M_A1_rigidez, M_A1)
# Contraste con B-11 (FIM.jl, método directo de rigidez, b11.json)
b11 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b11.json"))
@assert b11["datos"]["L"] == L1 && b11["datos"]["w"] == w && b11["datos"]["E"] == E && b11["datos"]["I"] == I
@assert cerca(b11["matricial"]["reacciones_Y"][end], X1; rtol = 1e-9)
@assert cerca(b11["matricial"]["M"][1], M_A1; rtol = 1e-9)
@assert cerca(b11["matricial"]["phi"][end], phi_B1; rtol = 1e-9)

# Diagramas (para las figuras): valores en x = 0, L/4, L/2, 3L/4, L
xs1 = collect(range(0, L1; length = 9))
V(x) = -(w * (L1 - x) - X1)                       # V = −dM/dx (ADR-010)

# =====================================================================
# 3.4 · Matriz de flexibilidad: viga continua de tres vanos iguales L con
# carga uniforme w. Estructura base: biapoyada de luz 3L. Redundantes: las
# reacciones de los apoyos interiores X₁ (x = L) y X₂ (x = 2L), hacia arriba.
# =====================================================================
#region matriz_flexibilidad
L3 = 2.0                                          # m, luz de cada vano (SIN)
l = 3L3                                           # luz de la estructura base
xr = [L3, 2L3]                                    # puntos de las redundantes
# f_ij: flecha ↑ en i por X_j = 1 ↑ (positiva en el sentido de la carga unidad)
F = [flecha_biapoyada_puntual(xr[i], xr[j], 1.0, l, EI) for i in 1:2, j in 1:2]
# δ_i0: flecha ↑ en i por la carga w ↓ (negativa)
d0 = [-flecha_biapoyada_uniforme(xr[i], w, l, EI) for i in 1:2]
X = F \ (-d0)                                     # compatibilidad F·X + δ₀ = 0 (sin inversas)
#endregion
R_ext = (3w * L3 - sum(X)) / 2                    # reacciones extremas por simetría
M_apoyo = R_ext * L3 - w * L3^2 / 2               # flector sobre el apoyo interior
@assert isapprox(F, F'; rtol = 1e-14)              # Maxwell (las dos ramas de la fórmula)
@assert isposdef(Symmetric(F))
@assert cerca(F[1, 1], 4L3^3 / (9EI)) && cerca(F[1, 2], 7L3^3 / (18EI))
@assert cerca(d0[1], -11w * L3^4 / (12EI))
@assert cerca(X[1], 1.1w * L3) && cerca(X[2], 1.1w * L3)
@assert cerca(R_ext, 0.4w * L3) && cerca(M_apoyo, -0.1w * L3^2)

# --- Contraste con el motor de rigidez (FIM.jl): la viga continua completa.
#region continua_rigidez
coord3 = [0.0 0.0; L3 0.0; 2L3 0.0; 3L3 0.0]
gdl3 = numerar_gdl(4, 3)                          # (u_X, u_Y, φ) por nudo
K3 = zeros(12, 12); f3 = zeros(12)
for e in 1:3
    ex, ey = coordenadas_elemento(coord3, (e, e + 1))
    g = gdl_elemento(gdl3, (e, e + 1))
    ensamblar!(K3, f3, g, rigidez_viga2d(ex, ey; E = E, A = A, I = I),
               cargas_nodales_equivalentes_viga2d(ex, ey; qy = -w))
end
apoyos = [gdl3[1, 1]; gdl3[:, 2]]                 # u_X en A; u_Y en los cuatro apoyos
u3, r3 = resolver(K3, f3, apoyos; gdl = gdl3, coord = coord3)
#endregion
push!(condiciones, diagnosticar_rigidez(K3, apoyos).condicion)
@assert cerca(r3[gdl3[2, 2]], X[1]; rtol = 1e-9) && cerca(r3[gdl3[3, 2]], X[2]; rtol = 1e-9)
@assert cerca(r3[gdl3[1, 2]], R_ext; rtol = 1e-9)
ex2, ey2 = coordenadas_elemento(coord3, (2, 3))
ez2 = esfuerzos_viga2d(ex2, ey2, extraer_desplazamientos(gdl_elemento(gdl3, (2, 3)), u3);
                       E = E, A = A, I = I, qy = -w)
@assert cerca(ez2.M[1], M_apoyo; rtol = 1e-9)

# --- Puente flexibilidad ↔ rigidez: la rigidez condensada de la estructura
# base en los gdl de las redundantes es la inversa de F.
#region puente_condensacion
apoyos_base = [gdl3[1, 1], gdl3[1, 2], gdl3[4, 2]]     # biapoyada de luz 3L
t = [gdl3[2, 2], gdl3[3, 2]]                            # gdl de las redundantes
o = setdiff(1:12, apoyos_base, t)                        # resto de gdl libres
Kc = K3[t, t] - K3[t, o] * (K3[o, o] \ K3[o, t])         # condensación estática
producto = Kc * F                                        # debe ser la identidad
#endregion
push!(condiciones, diagnosticar_rigidez(K3, apoyos_base).condicion)
@assert norm(producto - Matrix(1.0LinearAlgebra.I, 2, 2), Inf) < 1e-9

# =====================================================================
# Problema resuelto 2 y E03 · B-13: brazo reforzado con tirante.
# Flexibilidad programada término a término (como en el laboratorio) y
# contraste con el motor de rigidez de FIM.jl (resolver_b13) y con b13.json.
# =====================================================================
#region e03_flexibilidad
function tirante_flexibilidad(; L, h, E, A, I, Et, At, P)
    Lt = hypot(L, h); s = h / Lt; c = L / Lt        # geometría del tirante
    fb = s^2 * L^3 / (3E * I)                       # flexión del brazo
    fa = c^2 * L / (E * A)                          # axil del brazo
    ft = Et * At > 0 ? Lt / (Et * At) : Inf         # alargamiento del tirante
    f11 = fb + fa + ft                              # coeficiente de flexibilidad
    d1P = -P * s * L^3 / (3E * I)                   # término de carga
    X = isfinite(ft) ? -d1P / f11 : 0.0             # f11·X + d1P = 0
    F = P - X * s                                   # carga que se queda el brazo
    return (; Lt, s, c, fb, fa, ft, f11, d1P, X, F,
            fraccion = X * s / P,                   # parte de P que recoge el tirante
            delta = F * L^3 / (3E * I),             # flecha de B (hacia abajo)
            delta0 = P * L^3 / (3E * I))            # voladizo de referencia sin tirante (B-08/B-13)
end
#endregion
d13 = DATOS_B13
sol_e03 = tirante_flexibilidad(; d13...)
b13 = leer_referencia(joinpath(RAIZ, "data", "referencia", "b13.json"))
# Tolerancias frente a b13.json (ficha de B-13, §8): el motor resuelve con
# κ(K̃) = 2,74, así que X lleva un error relativo ≲ 10·κ·eps ≈ 6·10⁻¹⁵; δ sale
# de F = P − X sen α, que lo amplifica por P/F = 17,2 (≈ 10⁻¹³). f11 es la
# misma fórmula cerrada (≈ 30 operaciones, 50·eps ≈ 10⁻¹⁴). Se usan 10⁻¹²,
# 10⁻¹¹ y 10⁻¹³, con margen ≥ 10 sobre esas cotas.
@assert cerca(sol_e03.X, b13["matricial"]["X"]; rtol = 1e-12)
@assert cerca(sol_e03.delta, b13["matricial"]["delta"]; rtol = 1e-11)
@assert cerca(sol_e03.f11, b13["analitica"]["f11"]; rtol = 1e-13)
sol13 = resolver_b13(; d13...)
ana13 = AnaliticaB13.solucion(; d13...)
push!(condiciones, sol13.diagnostico.condicion)
@assert cerca(sol13.N_tirante, sol_e03.X; rtol = 1e-12)
# Menabrea: dU/dX = 0 en la solución. Derivada analítica de
# U(X) = F²L³/(6EI) + (X cos α)²L/(2EA) + X²L_t/(2E_tA_t), con F = P − X sen α,
# y contraste con diferencias centradas (paso relativo 10⁻⁴). Escala: |dU/dX| en
# X = 0, que vale P sen α L³/(3EI) = −δ₁P.
Uf(Xv) = AnaliticaB13.estatica(Xv; d13...).U
dUdX(Xv) = -sol_e03.s * (d13.P - Xv * sol_e03.s) * d13.L^3 / (3d13.E * d13.I) +
           Xv * sol_e03.c^2 * d13.L / (d13.E * d13.A) + Xv * sol_e03.Lt / (d13.Et * d13.At)
escala_U = abs(dUdX(0.0))
@assert abs(dUdX(sol_e03.X)) <= 1e-12 * escala_U
hX = 1e-4 * sol_e03.X
@assert abs((Uf(sol_e03.X + hX) - Uf(sol_e03.X - hX)) / (2hX)) <= 1e-6 * escala_U
@assert Uf(sol_e03.X) < Uf(sol_e03.X + hX) && Uf(sol_e03.X) < Uf(sol_e03.X - hX)

# --- Interactivo: barrido del área del tirante (factor sobre A_t de B-13)
# y de la altura h del anclaje, con flexibilidad y con el motor de rigidez.
# Tolerancia del barrido (motor frente a flexibilidad): la cota de una
# resolución estable, 10·κ·eps, multiplicada por la amplificación P/F de la
# flecha, se calcula abajo (barrido_contraste.cota_*); TOL_BARRIDO = 10⁻⁸ es una
# cota holgada, con un margen de varios cientos sobre ella.
const TOL_BARRIDO = 1e-8
factores = [0.0, 0.01, 0.03, 0.1, 0.3, 0.5, 1.0, 2.0, 3.0, 10.0, 100.0]
barrido_At = map(factores) do k
    a = tirante_flexibilidad(; d13..., At = k * d13.At)
    s = k == 0 ? resolver_b13(; d13..., con_tirante = false) :
                 resolver_b13(; d13..., At = k * d13.At)
    push!(condiciones, s.diagnostico.condicion)
    @assert cerca(-s.v_B, a.delta; rtol = TOL_BARRIDO, atol = 1e-15)
    @assert cerca(s.N_tirante, a.X; rtol = TOL_BARRIDO, atol = 1e-9)
    (factor = k, At = k * d13.At, X = a.X, fraccion = a.fraccion,
     delta = a.delta, delta_rel = a.delta / a.delta0,
     delta_matricial = -s.v_B, X_matricial = s.N_tirante)
end
Pcr = π^2 * d13.E * d13.I / (2d13.L)^2               # N
alturas = [0.05, 0.1, 0.25, 0.5, 1.0, 1.5, 2.0]
barrido_h = map(alturas) do hh
    a = tirante_flexibilidad(; d13..., h = hh)
    s = resolver_b13(; d13..., h = hh)
    push!(condiciones, s.diagnostico.condicion)
    @assert cerca(-s.v_B, a.delta; rtol = TOL_BARRIDO)
    @assert cerca(s.N_tirante, a.X; rtol = TOL_BARRIDO)
    (h = hh, alfa_deg = rad2deg(atan(hh, d13.L)), X = a.X, X_kN = a.X / 1e3, fraccion = a.fraccion,
     delta_rel = a.delta / a.delta0, delta_matricial = -s.v_B,
     N_brazo_kN = -a.X * a.c / 1e3, N_Pcr_pct = 100 * a.X * a.c / Pcr)
end
# Carga crítica de Euler del brazo como voladizo (K = 2, cota conservadora;
# ficha de B-13, §2) y barrido fino de h para localizar el máximo de X.
h_fino = range(0.05, 2.0; length = 391)
X_fino = [tirante_flexibilidad(; d13..., h = hh).X for hh in h_fino]
i_max = argmax(X_fino)
@assert 1 < i_max < length(h_fino)               # máximo interior: X no es monótono en h
N_Pcr_max_pct = maximum(100 * tirante_flexibilidad(; d13..., h = hh).X *
                        tirante_flexibilidad(; d13..., h = hh).c / Pcr for hh in h_fino)
doble = tirante_flexibilidad(; d13..., At = 2d13.At)

# =====================================================================
# Grado de hiperestaticidad de los ejemplos (3.1): GH = r − 3 para una pieza
# abierta; GH = r + 3·(anillos cerrados) − 3 − (liberaciones internas)… se
# documentan en el texto; aquí solo los que se usan como respuesta.
# =====================================================================
#region grado
# GH = r + 3c − 3 − e (r reacciones, c anillos cerrados, e ecuaciones de
# condición). E03 se cuenta por piezas: 3 por pieza en lugar de 3 en total.
grado(; r, c = 0, e = 0, piezas = 1) = r + 3c - 3piezas - e
#endregion
gh = (voladizo = grado(r = 3), empotrada_apoyada = grado(r = 4),
      biempotrada = grado(r = 6), continua_3_vanos = grado(r = 5),
      brazo_tirante = grado(r = 5 + 2, piezas = 2),      # 3 en A, 2 en C y 2 en la rótula B
      portico_biempotrado = grado(r = 6),
      portico_rotula = grado(r = 6, e = 1))
@assert gh.empotrada_apoyada == 1 && gh.continua_3_vanos == 2 && gh.brazo_tirante == 1
@assert gh.portico_biempotrado == 3 && gh.portico_rotula == 2

# κ declarado para la reproducibilidad: el mayor de todas las resoluciones,
# multiplicado por la amplificación P/F de las magnitudes de B-13 que se
# obtienen por cancelación (F = P − X sen α; con A_t × 100, P/F ≈ 150) y por
# 10 de margen para las magnitudes derivadas.
amplificacion = maximum(d13.P / tirante_flexibilidad(; d13..., At = k * d13.At).F for k in factores)
condicion = 10 * maximum(condiciones) * amplificacion

# Contraste del barrido para la gráfica de 6.3. La diferencia observada es
# ruido de redondeo y cambia entre plataformas: se guarda solo la potencia de
# diez que la acota (estable), no su valor. La cota teórica sí es reproducible.
dif_max = maximum(abs(f.delta_matricial - f.delta) / f.delta for f in barrido_At if f.factor > 0)
dif_exp10 = ceil(Int, log10(dif_max))
@assert dif_max < 10.0^dif_exp10 <= TOL_BARRIDO / 100
cota = 10 * maximum(condiciones) * eps() * amplificacion
cota_exp10 = floor(Int, log10(cota))
@assert cota < TOL_BARRIDO / 100

documento = (
    capitulo = "F03",
    aviso = "Datos sintéticos de los benchmarks B-11 y B-13 (clase SIN, ADR-007); no son datos del colector. Secuencia de modelos docentes idealizados; no es un cálculo industrial certificado ni reproduce planos constructivos no disponibles.",
    clases_de_dato = "ADR-007: SIN datos sintéticos, HIP hipótesis docente, NUM resultado numérico",
    presentacion = "Claves sin sufijo en SI (N, m, Pa, rad, m/N); sufijos de presentación: _kN, _kNm, _mm, _mrad, _pct, _um_kN (μm/kN, flexibilidad)",
    gh = gh,
    pr1 = (
        clase = "SIN (datos de B-11); NUM (resultados)",
        L = L1, w = w, w_kN = w / 1e3, E = E, I = I, EI = EI,
        E_GPa = E / 1e9, I_cm4 = I * 1e8, EI_kNm2 = EI / 1e3,
        f11 = f11, f11_um_kN = f11 * 1e9, d10 = d10, d10_mm = d10 * 1e3,
        X = X1, X_kN = X1 / 1e3, R_A_kN = R_A1 / 1e3,
        M_A = M_A1, M_A_kNm = M_A1 / 1e3,
        M0_A_kNm = M0(0.0) / 1e3, Xm1_A_kNm = X1 * m1(0.0) / 1e3,
        x_max = x_max1, M_max = M_max1, M_max_kNm = M_max1 / 1e3,
        phi_B = phi_B1, phi_B_mrad = phi_B1 * 1e3,
        k_BB = k_BB, m_emp_kNm = m_emp / 1e3,
        x = xs1, M_x = M.(xs1), V_x = V.(xs1),
        # errores típicos (diagnósticos «valor»)
        M_A_reac_kNm = (w * L1^2 / 2 - X1 * L1) / 1e3,   # momento de reacción (antihorario +)
        M_reac_voladizo_kNm = w * L1^2 / 2 / 1e3,        # error: reacción del voladizo sin B
        X_reparto_igual_kN = w * L1 / 2 / 1e3,   # error: repartir wL a partes iguales
        M_biapoyada_kNm = w * L1^2 / 8 / 1e3,    # error: tomar el máximo de la biapoyada
    ),
    matriz = (
        clase = "SIN; NUM",
        L = L3, w = w, w_kN = w / 1e3, l = l,
        F = F, F_um_kN = F .* 1e9,
        f11_um_kN = F[1, 1] * 1e9, f12_um_kN = F[1, 2] * 1e9,
        d0 = d0, d0_mm = d0 .* 1e3,
        X = X, X_kN = X ./ 1e3, X1_kN = X[1] / 1e3,
        R_ext_kN = R_ext / 1e3, M_apoyo_kNm = M_apoyo / 1e3,
        X_sin_acoplamiento_kN = -d0[1] / F[1, 1] / 1e3,   # error: ignorar f12
        reacciones_matricial_kN = [r3[gdl3[i, 2]] for i in 1:4] ./ 1e3,
        Kc = Kc, producto_Kc_F = producto,
        l_sobre_d0 = l / abs(d0[1]),            # la flecha ficticia de la base es l/…
    ),
    e03 = (
        clase = "SIN (datos de B-13); HIP (modelo); NUM (resultados)",
        datos = d13,
        P_kN = d13.P / 1e3, A_cm2 = d13.A * 1e4, I_cm4 = d13.I * 1e8, At_cm2 = d13.At * 1e4,
        E_GPa = d13.E / 1e9, Et_GPa = d13.Et / 1e9,
        k_b_kN_mm = ana13.k_brazo / 1e6, k_t_kN_mm = ana13.k_tirante / 1e6,
        delta_axil_rigido_mm = ana13.delta_brazo_axil_rigido * 1e3,
        Lt = sol_e03.Lt, sen_alfa = sol_e03.s, cos_alfa = sol_e03.c, alfa_deg = rad2deg(atan(d13.h, d13.L)),
        f_flexion = sol_e03.fb, f_axil = sol_e03.fa, f_tirante = sol_e03.ft, f11 = sol_e03.f11,
        f_flexion_um_kN = sol_e03.fb * 1e9, f_axil_um_kN = sol_e03.fa * 1e9,
        f_tirante_um_kN = sol_e03.ft * 1e9, f11_um_kN = sol_e03.f11 * 1e9,
        f_flexion_pct = 100 * sol_e03.fb / sol_e03.f11, f_axil_pct = 100 * sol_e03.fa / sol_e03.f11,
        f_tirante_pct = 100 * sol_e03.ft / sol_e03.f11,
        d1P = sol_e03.d1P, d1P_mm = sol_e03.d1P * 1e3,
        X = sol_e03.X, X_kN = sol_e03.X / 1e3, F = sol_e03.F, F_kN = sol_e03.F / 1e3,
        fraccion_pct = 100 * sol_e03.fraccion,
        delta = sol_e03.delta, delta_mm = sol_e03.delta * 1e3,
        delta0 = sol_e03.delta0, delta0_mm = sol_e03.delta0 * 1e3,
        reduccion = sol_e03.delta0 / sol_e03.delta,
        N_brazo_kN = -sol_e03.X * sol_e03.c / 1e3, V_brazo_kN = -sol_e03.F / 1e3,
        M_A_kNm = -sol_e03.F * d13.L / 1e3, M0_A_kNm = -d13.P * d13.L / 1e3,
        M_reduccion = d13.P / sol_e03.F,
        X_matricial = sol13.N_tirante, delta_matricial = -sol13.v_B,
        X_sin_axil_brazo_kN = -sol_e03.d1P / (sol_e03.fb + sol_e03.ft) / 1e3,   # error: olvidar f_axil
        X_error_sen_kN = d13.P / 1e3,                               # error: X = P (sin proyectar)
        X_toda_carga_kN = d13.P / sol_e03.s / 1e3,                  # error: X sen α = P (el tirante lo recoge todo)
        fraccion_sin_proyectar_pct = 100 * sol_e03.X / d13.P,       # error: 100·X/P
        Pcr_kN = Pcr / 1e3, N_Pcr_pct = 100 * sol_e03.X * sol_e03.c / Pcr,
        N_Pcr_max_pct = N_Pcr_max_pct, h_Xmax = h_fino[i_max], X_max_kN = X_fino[i_max] / 1e3,
        doble_At_fraccion_pct = 100 * doble.fraccion,
        doble_At_delta_rel = doble.delta / doble.delta0,
    ),
    reproducibilidad = (
        condicion_declarada = condicion,
        condicion_max = maximum(condiciones),
        amplificacion_P_F = amplificacion,
        nota = "metadatos.condicion = 10·max(κ₂(K̃))·max(P/F), con K̃ la rigidez reducida escalada por su diagonal de cada resolución (viga de tres vanos, base y barridos de B-13) y F = P − X sen α (A_t × 100 da P/F ≈ 150). Solo fija la tolerancia de reproducibilidad del JSON (rtol = 100·κ·eps en comprobar_referencias.jl); no es el número de condición de ninguna matriz ni la tolerancia de verificación.",
    ),
    barrido_contraste = (
        tol = TOL_BARRIDO, tol_exp10 = round(Int, log10(TOL_BARRIDO)),
        dif_exp10 = dif_exp10,                       # todas las diferencias < 10^dif_exp10
        cota_mant = cota / 10.0^cota_exp10, cota_exp10 = cota_exp10,
        margen = TOL_BARRIDO / cota,
    ),
    barrido_At = barrido_At,
    barrido_h = barrido_h,
)

destino = escribir_referencia(joinpath(RAIZ, "data", "referencia", "f03.json"), documento;
                              generador = @__FILE__, fecha = FECHA, raiz = RAIZ,
                              condicion = condicion,
                              # b11.json y b13.json se leen como contraste, pero no se
                              # declaran como entradas: la CI los regenera antes en otra
                              # plataforma y pueden diferir en los últimos bits (son
                              # «equivalentes», no idénticos), lo que cambiaría su huella.
                              # Sus generadores y FIM.jl/src sí quedan cubiertos por huellas.
                              entradas = [joinpath(pkgdir(FIM), "analiticas", "b13_brazo_tirante.jl"),
                                          joinpath(pkgdir(FIM), "ejemplos", "b13_brazo_tirante.jl")])
println("escrito ", relpath(destino, RAIZ), "  (κ declarado = ", round(condicion; sigdigits = 4), ")")
