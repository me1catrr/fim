# =============================================================================
# F01 · Práctica E01: de la roseta extensométrica a las tensiones principales.
# SOLUCIÓN de referencia (la plantilla del alumnado es ../practica_e01.jl).
#
# Modelo (hipótesis docentes):
#   - Punto del alma del brazo en TENSIÓN PLANA (σz = τxz = τyz = 0).
#   - Material homogéneo, isótropo y elástico lineal; pequeñas deformaciones.
#   - Roseta rectangular: galgas a 0°, 45° y 90° del eje x del punto.
#     En el código, x e y son los ejes x̄, ȳ de la galga sobre el alma (x̄ a lo
#     largo del brazo, ȳ = x̄ girado +90°); z es la normal al alma, que es el
#     eje de seguimiento x del colector. No se mezclan con los ejes globales.
#   - Convenio de signos del curso: tracción positiva; distorsión ingenieril
#     γxy = 2εxy; Voigt [εx, εy, γxy] y [σx, σy, τxy].
#   - Unidades SI dentro de las funciones: Pa y deformaciones adimensionales.
#
# Solo biblioteca estándar: el alumnado escribe cada paso sin cajas negras y
# lo contrasta después con FIM.jl. Código original de FIM (MIT).
# Lo prueban code/julia/f01/test/runtests.jl (CI) y code/julia/f01/comprobar.jl.
# =============================================================================

#region roseta
"""
    roseta_a_voigt(ε_a, ε_b, ε_c) -> [εx, εy, γxy]

Roseta rectangular a 0°, 45° y 90°. La galga a θ mide
ε(θ) = εx cos²θ + εy sen²θ + γxy sen θ cos θ, así que
ε_a = εx, ε_c = εy y ε_b = (εx + εy + γxy)/2, de donde γxy = 2ε_b − ε_a − ε_c.
"""
roseta_a_voigt(ε_a, ε_b, ε_c) = [float(ε_a), float(ε_c), 2ε_b - ε_a - ε_c]
#endregion

#region constitutiva
"""
    matriz_D_tension_plana(E, ν) -> Matrix 3×3 (Pa)

Ley de Hooke en tensión plana, con Voigt y γ ingenieril:
D = E/(1−ν²) [1 ν 0; ν 1 0; 0 0 (1−ν)/2]. Su término D₃₃ es G = E/[2(1+ν)].
Rechaza datos que no corresponden a un material isótropo estable.
"""
function matriz_D_tension_plana(E, ν)
    E < 1 && ν > 1 && throw(ArgumentError("E = $E y ν = $ν: parece que se intercambian los argumentos; el orden es (E en Pa, ν)"))
    E > 0 || throw(ArgumentError("E = $E: el módulo de elasticidad debe ser positivo (en Pa)"))
    -1 < ν < 0.5 || throw(ArgumentError("ν = $ν: un material isótropo estable exige −1 < ν < 1/2"))
    c = E / (1 - ν^2)
    return c .* [1 ν 0; ν 1 0; 0 0 (1 - ν)/2]
end

"""
    tensiones_plano(D, ε) -> [σx, σy, τxy] (Pa)

σ = D ε en notación de Voigt. `ε` debe llevar γxy, no εxy.
"""
tensiones_plano(D, ε) = D * ε

"""
    deformacion_z(ε, ν) -> εz

En tensión plana, σz = 0 obliga a εz = −ν (εx + εy)/(1 − ν).
"""
deformacion_z(ε, ν) = -ν * (ε[1] + ε[2]) / (1 - ν)
#endregion

#region principales
"""
    principales_tension_plana(σ) -> (σ₁, σ₂, σ₃)

Principales de un estado de tensión plana [σx, σy, τxy], incluido σz = 0,
ordenados σ₁ ≥ σ₂ ≥ σ₃. En el plano: centro c = (σx + σy)/2 y radio
R = √(((σx − σy)/2)² + τxy²) del círculo de Mohr.
"""
function principales_tension_plana(σ)
    c = (σ[1] + σ[2]) / 2
    R = hypot((σ[1] - σ[2]) / 2, σ[3])
    return Tuple(sort([c + R, c - R, 0.0]; rev = true))
end

"""
    tau_max(p) -> τmax = (σ₁ − σ₃)/2 con los TRES principales.
"""
tau_max(p) = (p[1] - p[end]) / 2

"""
    densidad_energia_plano(σ, ε) -> W (J/m³)

W = ½ (σx εx + σy εy + τxy γxy). En tensión plana σz = 0, así que εz no
aporta. Con γ ingenieril el término de cortante no lleva factor 2.
"""
densidad_energia_plano(σ, ε) = (σ[1] * ε[1] + σ[2] * ε[2] + σ[3] * ε[3]) / 2
#endregion

#region datos
"""
    datos_e01() -> NamedTuple

Acero del colector (valores normativos de la especificación) y lecturas
SINTÉTICAS de la roseta del alma del brazo.
"""
datos_e01() = (E = 210e9, ν = 0.3, fy = 275e6,
               ε_a = 500e-6, ε_b = 300e-6, ε_c = -200e-6)
#endregion

#region calculo
"""
    calcular_e01(d = datos_e01()) -> NamedTuple

Cadena completa: roseta → deformaciones → tensiones → principales → τmax,
Tresca y energía. Todo en SI.
"""
function calcular_e01(d = datos_e01())
    ε = roseta_a_voigt(d.ε_a, d.ε_b, d.ε_c)
    D = matriz_D_tension_plana(d.E, d.ν)
    σ = tensiones_plano(D, ε)
    p = principales_tension_plana(σ)
    return (ε = ε, εz = deformacion_z(ε, d.ν), D = D, σ = σ, principales = p,
            τmax = tau_max(p), tresca = p[1] - p[3], W = densidad_energia_plano(σ, ε),
            uso = (p[1] - p[3]) / d.fy)
end
#endregion

#region informe
function informe_e01(r = calcular_e01())
    me(x) = round(x * 1e6; digits = 1)
    MPa(x) = round(x / 1e6; digits = 2)
    println("E01 · punto de la roseta (tensión plana)")
    println("  εx = ", me(r.ε[1]), " με, εy = ", me(r.ε[2]), " με, γxy = ", me(r.ε[3]), " με, εz = ", me(r.εz), " με")
    println("  σx = ", MPa(r.σ[1]), " MPa, σy = ", MPa(r.σ[2]), " MPa, τxy = ", MPa(r.σ[3]), " MPa")
    println("  σ₁ = ", MPa(r.principales[1]), " MPa, σ₂ = ", MPa(r.principales[2]), " MPa, σ₃ = ", MPa(r.principales[3]), " MPa")
    println("  τmax = ", MPa(r.τmax), " MPa; Tresca/fy = ", round(100r.uso; digits = 1), " %; W = ", round(r.W; digits = 1), " J/m³")
end
#endregion

if abspath(PROGRAM_FILE) == @__FILE__
    informe_e01()
end
