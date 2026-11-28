"""
    TensionesF01

Propuesta de la línea F01 (oleada 1) para `FIM.jl`: tensiones, deformaciones y
relaciones constitutivas de un sólido elástico lineal e isótropo en un punto.
La integra la línea Núcleo en `src/tensiones.jl` (hito N1b); después esta
carpeta se retira.

# Hipótesis

- Pequeños desplazamientos y pequeñas deformaciones (|∂uᵢ/∂xⱼ| ≪ 1).
- Material homogéneo, isótropo y elástico lineal (Hooke generalizada).
- Tensor de tensiones simétrico (sin pares distribuidos).

# Unidades (SI coherente, especificación del colector §2)

Tensiones y módulos en Pa; longitudes y desplazamientos en m; deformaciones
adimensionales (m/m); giros en rad; densidad de energía en J/m³ (= Pa).
Ninguna función convierte unidades: quien llama pasa SI.

# Convenios (ADR-010; `planificacion/convenio-signos.md`)

- Tracción positiva. `σ[i,j]`: componente según `j` sobre el plano de
  normal `i`, positiva si apunta en el sentido positivo del eje en la cara de
  normal exterior positiva. Con `σ` simétrica, el vector tensión sobre el
  plano de normal `n` es `t = σ n` (Cauchy).
- `ε[i,j]` es el tensor de deformaciones (parte simétrica del gradiente de
  desplazamientos). Las distorsiones **ingenieriles** son `γᵢⱼ = 2 εᵢⱼ` (i ≠ j).
- Notación de Voigt (orden de CALFEM `hooke`):
  `[εx, εy, εz, γxy, γxz, γyz]` y `[σx, σy, σz, τxy, τxz, τyz]`.
  En los estados planos: `[εx, εy, γxy]` y `[σx, σy, τxy]`.
- Valores principales ordenados `λ₁ ≥ λ₂ ≥ λ₃`.
- Cambio de base: `Q` tiene por **filas** los vectores de la nueva base escritos
  en la antigua; `A' = Q A Qᵀ`.
- Ejes: (x, y, z) son ejes cartesianos **del punto material** declarados en cada
  problema. No se mezclan con el sistema global físico, el computacional 2D ni
  el local de barra (ADR-012) sin declarar la transformación.

# Procedencia

Las funciones de tensiones se adaptan de `resistencia@3b2d487`,
`Resistencia.jl/src/Tensiones.jl` (MIT, © 2026 Rafael Castro Triguero). Cambios:
SI en lugar de MPa·mm, nombres de ADR-011 sin caracteres no ASCII en la API
pública y funciones nuevas de deformaciones y constitutivas. Detalle en el
`README.md` de esta carpeta.
"""
module TensionesF01

using LinearAlgebra

export es_simetrica, normalizar, vector_tension, componentes_plano,
       matriz_rotacion_ejes, es_ortogonal, rotar_tensor,
       principales, principales_cubica, invariantes, esferico_desviador,
       circulos_mohr, tau_max,
       tensor_deformaciones, tensor_giro, alargamiento_unitario,
       distorsion_angular, deformacion_volumetrica,
       comprobar_elasticas, constantes_lame, modulo_cortante,
       modulo_volumetrico, modulos_desde_lame,
       tension_desde_deformacion, deformacion_desde_tension,
       matriz_constitutiva, voigt_deformacion, voigt_tension,
       deformacion_z_tension_plana, tension_z_deformacion_plana,
       tensor_estado_plano, densidad_energia, deformaciones_roseta_rectangular

# ---------------------------------------------------------------------------
# Tensor de tensiones en un punto (previo: ERM-I y Bloque II; aquí, verificación)
# ---------------------------------------------------------------------------

"""
    es_simetrica(A; rtol = 1e-12) -> Bool

¿`A` es 3×3 y simétrica? La tolerancia es relativa a la mayor componente,
sin suelo absoluto: vale igual para tensiones en Pa y para deformaciones.
"""
function es_simetrica(A::AbstractMatrix; rtol = 1e-12)
    size(A) == (3, 3) || return false
    escala = maximum(abs, A)
    escala == 0 && return true
    return maximum(abs, A - A') <= rtol * escala
end

"""
    normalizar(n) -> n̂

Vector unitario de `n` (3 componentes). Falla con un mensaje si `n` es nulo.
"""
function normalizar(n::AbstractVector)
    length(n) == 3 || throw(ArgumentError("la normal debe tener 3 componentes"))
    m = norm(n)
    m > 0 || throw(ArgumentError("la normal no puede ser el vector nulo"))
    return collect(float.(n)) ./ m
end

# region traccion
"""
    vector_tension(σ, n) -> t

Vector tensión (Pa) sobre el plano de normal `n` (no hace falta que sea
unitaria): fórmula de Cauchy `t = σ n̂`.
"""
function vector_tension(σ::AbstractMatrix, n::AbstractVector)
    es_simetrica(σ) || throw(ArgumentError("σ debe ser simétrica (sin pares distribuidos)"))
    return σ * normalizar(n)
end

"""
    componentes_plano(σ, n) -> (t, sigma_n, tau, tau_vec)

Descompone `t = σ n̂` en la componente normal `sigma_n = t·n̂` (positiva a
tracción) y la tangencial `tau_vec = t − sigma_n n̂`, de módulo `tau ≥ 0`. Pa.
"""
function componentes_plano(σ::AbstractMatrix, n::AbstractVector)
    n̂ = normalizar(n)
    t = vector_tension(σ, n̂)
    σn = dot(t, n̂)
    τvec = t - σn * n̂
    return (t = t, sigma_n = σn, tau = norm(τvec), tau_vec = τvec)
end
# endregion traccion

"""
    matriz_rotacion_ejes(eje, θ) -> Q

`Q` para **girar los ejes** un ángulo `θ` (rad) alrededor de `eje` (regla de
la mano derecha). Las filas de `Q` son los nuevos ejes en la base antigua.
Para `eje = (0, 0, 1)`: `Q = [c s 0; −s c 0; 0 0 1]`.
"""
function matriz_rotacion_ejes(eje::AbstractVector, θ::Real)
    k = normalizar(eje)
    K = [0 -k[3] k[2]; k[3] 0 -k[1]; -k[2] k[1] 0]
    R = cos(θ) * I + sin(θ) * K + (1 - cos(θ)) * (k * k')   # rotación activa (Rodrigues)
    return Matrix(R')                                        # Q = Rᵀ
end

"""¿`Q` es ortogonal (`Q Qᵀ = I`)? Con `propia = true` exige además `det Q = +1`."""
function es_ortogonal(Q::AbstractMatrix; rtol = 1e-12, propia = false)
    size(Q) == (3, 3) || return false
    ok = maximum(abs, Q * Q' - I) <= rtol
    return propia ? (ok && det(Q) > 0) : ok
end

"""
    rotar_tensor(A, Q) -> A'

Componentes del tensor simétrico de 2.º orden `A` (tensiones o deformaciones)
en la base cuyas filas son las de `Q`: `A' = Q A Qᵀ`.
"""
function rotar_tensor(A::AbstractMatrix, Q::AbstractMatrix)
    es_ortogonal(Q) || throw(ArgumentError("Q no es ortogonal"))
    return Q * A * Q'
end

# region principales
"""
    principales(A) -> (valores, vectores, Q)

Valores principales `λ₁ ≥ λ₂ ≥ λ₃` del tensor simétrico `A` (tensiones en Pa
o deformaciones) y sus direcciones (columnas unitarias de `vectores`).
Convenio de signo: `v₁` y `v₂` con su primera componente no nula positiva y
`v₃ = v₁ × v₂` (base dextrógira, `det = +1`). `Q = vectoresᵀ` cumple
`Q A Qᵀ = diag(valores)`. Con valores repetidos, las direcciones de ese
subespacio no son únicas.
"""
function principales(A::AbstractMatrix)
    es_simetrica(A) || throw(ArgumentError("el tensor debe ser simétrico"))
    F = eigen(Symmetric(Matrix{Float64}(A)))
    orden = sortperm(F.values; rev = true)
    λ = F.values[orden]
    V = F.vectors[:, orden]
    for j in 1:2
        i = findfirst(x -> abs(x) > 1e-12, V[:, j])
        if i !== nothing && V[i, j] < 0
            V[:, j] .*= -1
        end
    end
    V[:, 3] = cross(V[:, 1], V[:, 2])
    return (valores = λ, vectores = V, Q = Matrix(V'))
end
# endregion principales

"""
    principales_cubica(A) -> [λ₁, λ₂, λ₃]

Valores principales por la solución trigonométrica de la ecuación
característica, independiente de `eigen`: sirve para contrastar
`principales`. Cerca de raíces dobles está mal condicionada (error relativo
del orden de √eps ≈ 1e-8); el método de uso es `principales`.
"""
function principales_cubica(A::AbstractMatrix)
    I1, _, _ = invariantes(A)
    m = I1 / 3
    _, _, J2, J3 = esferico_desviador(A)
    escala = max(maximum(abs, A), floatmin(Float64))
    if J2 <= 1e-28 * escala^2
        return fill(m, 3)
    end
    arg = clamp((3 * sqrt(3) / 2) * J3 / J2^(3 / 2), -1.0, 1.0)
    θ = acos(arg) / 3
    r = 2 * sqrt(J2 / 3)
    return [m + r * cos(θ - 2π * k / 3) for k in 0:2]
end

"""
    invariantes(A) -> (I1, I2, I3)

`I1 = tr A`, `I2 = ½[(tr A)² − tr(A²)]`, `I3 = det A`: coeficientes de
`λ³ − I1 λ² + I2 λ − I3 = 0`. No dependen de los ejes.
"""
function invariantes(A::AbstractMatrix)
    I1 = tr(A)
    I2 = (tr(A)^2 - tr(A * A)) / 2
    I3 = det(A)
    return (I1, I2, I3)
end

"""
    esferico_desviador(A) -> (media, desviador, J2, J3)

Parte esférica `media = tr A / 3`, desviador `S = A − media·I` y sus
invariantes `J2 = ½ S:S`, `J3 = det S`.
"""
function esferico_desviador(A::AbstractMatrix)
    m = tr(A) / 3
    S = Matrix{Float64}(A) - m * I
    J2 = sum(abs2, S) / 2
    J3 = det(S)
    return (m, S, J2, J3)
end

# region mohr
"""
    circulos_mohr(λ) -> (c13, r13, c12, r12, c23, r23)

Centros y radios (Pa) de los tres círculos de Mohr a partir de
`λ₁ ≥ λ₂ ≥ λ₃`. El círculo grande es el 13.
"""
function circulos_mohr(λ::AbstractVector)
    s1, s2, s3 = λ
    s1 >= s2 >= s3 ||
        throw(ArgumentError("los valores principales deben venir ordenados λ₁ ≥ λ₂ ≥ λ₃"))
    return (c13 = (s1 + s3) / 2, r13 = (s1 - s3) / 2,
            c12 = (s1 + s2) / 2, r12 = (s1 - s2) / 2,
            c23 = (s2 + s3) / 2, r23 = (s2 - s3) / 2)
end

"""Tensión tangencial máxima absoluta `(λ₁ − λ₃)/2`: radio del círculo grande."""
tau_max(λ::AbstractVector) = (λ[1] - λ[3]) / 2
# endregion mohr

# ---------------------------------------------------------------------------
# Cinemática: deformaciones infinitesimales (ERM-II T3)
# ---------------------------------------------------------------------------

# region deformaciones
"""
    tensor_deformaciones(H) -> ε

Tensor de deformaciones infinitesimales, parte simétrica del gradiente de
desplazamientos `H[i,j] = ∂uᵢ/∂xⱼ`: `ε = (H + Hᵀ)/2`. Adimensional.
Hipótesis: |Hᵢⱼ| ≪ 1 (pequeñas deformaciones).
"""
function tensor_deformaciones(H::AbstractMatrix)
    size(H) == (3, 3) || throw(ArgumentError("H debe ser 3×3 (∂uᵢ/∂xⱼ)"))
    return (H + H') / 2
end

"""
    tensor_giro(H) -> ω

Parte antisimétrica del gradiente de desplazamientos, `ω = (H − Hᵀ)/2` (rad):
giro infinitesimal de sólido rígido del entorno del punto. No deforma.
"""
function tensor_giro(H::AbstractMatrix)
    size(H) == (3, 3) || throw(ArgumentError("H debe ser 3×3 (∂uᵢ/∂xⱼ)"))
    return (H - H') / 2
end

"""
    alargamiento_unitario(ε, n) -> ε_n

Alargamiento unitario de una fibra de dirección `n`: `ε_n = n̂ᵀ ε n̂`
(positivo si se alarga).
"""
alargamiento_unitario(ε::AbstractMatrix, n::AbstractVector) =
    (n̂ = normalizar(n); dot(n̂, ε * n̂))

"""
    distorsion_angular(ε, n, m) -> γ_nm

Distorsión angular **ingenieril** entre dos fibras ortogonales `n` y `m`:
`γ = 2 n̂ᵀ ε m̂` (rad), positiva si el ángulo recto entre ellas disminuye.
"""
function distorsion_angular(ε::AbstractMatrix, n::AbstractVector, m::AbstractVector)
    n̂, m̂ = normalizar(n), normalizar(m)
    abs(dot(n̂, m̂)) <= 1e-12 || throw(ArgumentError("n y m deben ser ortogonales"))
    return 2 * dot(n̂, ε * m̂)
end

"""
    deformacion_volumetrica(ε) -> e

Variación unitaria de volumen en pequeñas deformaciones: `e = tr ε`.
"""
deformacion_volumetrica(ε::AbstractMatrix) = tr(ε)
# endregion deformaciones

"""
    deformaciones_roseta_rectangular(ε_a, ε_b, ε_c) -> (eps_x, eps_y, gamma_xy)

Roseta rectangular de tres galgas a 0°, 45° y 90° del eje x, en una superficie
plana. Cada galga mide `ε(θ) = εx cos²θ + εy sen²θ + γxy senθ cosθ`, luego
`εx = ε_a`, `εy = ε_c`, `γxy = 2 ε_b − ε_a − ε_c`.
"""
function deformaciones_roseta_rectangular(ε_a::Real, ε_b::Real, ε_c::Real)
    return (eps_x = float(ε_a), eps_y = float(ε_c), gamma_xy = 2 * ε_b - ε_a - ε_c)
end

# ---------------------------------------------------------------------------
# Ecuaciones constitutivas: Hooke generalizada (ERM-II T4)
# ---------------------------------------------------------------------------

# region constantes
"""
    comprobar_elasticas(E, nu)

Comprueba los datos de un material isótropo y explica el error. `E` en Pa,
con `E > 0`; `−1 < nu < 1/2`, para que la energía de deformación sea definida
positiva. Si `E < 1` y `nu > 1`, lo más probable es que se hayan
intercambiado los argumentos.
"""
function comprobar_elasticas(E::Real, nu::Real)
    if E < 1 && nu > 1
        throw(ArgumentError("E = $E Pa y ν = $nu: ¿has intercambiado E y ν? " *
                            "El orden es (E, ν), con E en Pa y ν adimensional"))
    end
    E > 0 || throw(ArgumentError("E = $E Pa: el módulo de elasticidad debe ser positivo"))
    -1 < nu < 0.5 || throw(ArgumentError(
        "ν = $nu fuera de (−1, 1/2): con ν ≥ 1/2 el material sería incompresible " *
        "(λ y K infinitos) y con ν ≤ −1 la energía de deformación no sería positiva"))
    return nothing
end

"""
    constantes_lame(E, nu) -> (lambda, mu)

Constantes de Lamé (Pa) de un material isótropo:
`λ = E ν / ((1 + ν)(1 − 2ν))`, `μ = G = E / (2(1 + ν))`.
"""
function constantes_lame(E::Real, nu::Real)
    comprobar_elasticas(E, nu)
    λ = E * nu / ((1 + nu) * (1 - 2nu))
    μ = E / (2 * (1 + nu))
    return (lambda = λ, mu = μ)
end

"""Módulo de cortante `G = E / (2(1 + ν))` (Pa)."""
modulo_cortante(E::Real, nu::Real) = constantes_lame(E, nu).mu

"""Módulo de compresibilidad `K = E / (3(1 − 2ν))` (Pa): `p = −K tr ε`."""
function modulo_volumetrico(E::Real, nu::Real)
    comprobar_elasticas(E, nu)
    return E / (3 * (1 - 2nu))
end

"""
    modulos_desde_lame(lambda, mu) -> (E, nu)

Operación inversa de `constantes_lame`: `E = μ(3λ + 2μ)/(λ + μ)`,
`ν = λ / (2(λ + μ))`.
"""
function modulos_desde_lame(λ::Real, μ::Real)
    μ > 0 || throw(ArgumentError("μ = $μ Pa: el módulo de cortante debe ser positivo"))
    3λ + 2μ > 0 || throw(ArgumentError("3λ + 2μ debe ser positivo (K > 0)"))
    return (E = μ * (3λ + 2μ) / (λ + μ), nu = λ / (2 * (λ + μ)))
end
# endregion constantes

# region hooke
"""
    tension_desde_deformacion(ε, E, nu) -> σ

Hooke generalizada en forma de Lamé (3D, Pa): `σ = λ tr(ε) I + 2μ ε`.
"""
function tension_desde_deformacion(ε::AbstractMatrix, E::Real, nu::Real)
    es_simetrica(ε) || throw(ArgumentError("ε debe ser simétrico"))
    λ, μ = constantes_lame(E, nu)
    return λ * tr(ε) * Matrix(1.0I, 3, 3) + 2μ * ε
end

"""
    deformacion_desde_tension(σ, E, nu) -> ε

Forma inversa (flexibilidad): `ε = ((1 + ν) σ − ν tr(σ) I) / E`.
"""
function deformacion_desde_tension(σ::AbstractMatrix, E::Real, nu::Real)
    es_simetrica(σ) || throw(ArgumentError("σ debe ser simétrico"))
    comprobar_elasticas(E, nu)
    return ((1 + nu) * σ - nu * tr(σ) * Matrix(1.0I, 3, 3)) / E
end
# endregion hooke

"""
    voigt_deformacion(ε) -> [εx, εy, εz, γxy, γxz, γyz]

Notación de Voigt con distorsiones **ingenieriles** (`γ = 2 εᵢⱼ`).
"""
voigt_deformacion(ε::AbstractMatrix) =
    [ε[1, 1], ε[2, 2], ε[3, 3], 2ε[1, 2], 2ε[1, 3], 2ε[2, 3]]

"""
    voigt_tension(σ) -> [σx, σy, σz, τxy, τxz, τyz]
"""
voigt_tension(σ::AbstractMatrix) =
    [σ[1, 1], σ[2, 2], σ[3, 3], σ[1, 2], σ[1, 3], σ[2, 3]]

# region matriz_constitutiva
"""
    matriz_constitutiva(tipo, E, nu) -> D

Matriz constitutiva de un material elástico lineal e isótropo, con `σ = D ε`
en notación de Voigt y distorsiones ingenieriles (equivale a `hooke` de
CALFEM; ADR-011). `E` en Pa; `D` en Pa.

| `tipo` | Hipótesis | ε | σ | Tamaño |
|:--|:--|:--|:--|:--|
| `:tension_plana` | σz = τxz = τyz = 0 (lámina delgada, superficie libre) | [εx, εy, γxy] | [σx, σy, τxy] | 3×3 |
| `:deformacion_plana` | εz = γxz = γyz = 0 (sólido largo coartado según z) | [εx, εy, γxy] | [σx, σy, τxy] | 3×3 |
| `:tridimensional` | — | [εx, εy, εz, γxy, γxz, γyz] | [σx, σy, σz, τxy, τxz, τyz] | 6×6 |

Fuera del plano: en tensión plana `εz = −ν(εx + εy)/(1 − ν)`
(`deformacion_z_tension_plana`); en deformación plana `σz = ν(σx + σy)`
(`tension_z_deformacion_plana`). A diferencia de CALFEM, la deformación plana
devuelve 3×3 y no 4×4: σz se recupera aparte.
"""
function matriz_constitutiva(tipo::Symbol, E::Real, nu::Real)
    comprobar_elasticas(E, nu)
    if tipo === :tension_plana
        c = E / (1 - nu^2)
        return c * [1.0 nu 0.0;
                    nu 1.0 0.0;
                    0.0 0.0 (1 - nu) / 2]
    elseif tipo === :deformacion_plana
        c = E / ((1 + nu) * (1 - 2nu))
        return c * [1 - nu nu 0.0;
                    nu 1 - nu 0.0;
                    0.0 0.0 (1 - 2nu) / 2]
    elseif tipo === :tridimensional
        λ, μ = constantes_lame(E, nu)
        D = zeros(6, 6)
        D[1:3, 1:3] .= λ
        for i in 1:3
            D[i, i] += 2μ
            D[i + 3, i + 3] = μ
        end
        return D
    else
        throw(ArgumentError("tipo «$tipo» no reconocido: usa :tension_plana, " *
                            ":deformacion_plana o :tridimensional"))
    end
end
# endregion matriz_constitutiva

"""
    deformacion_z_tension_plana(eps_x, eps_y, nu) -> eps_z

En tensión plana (σz = 0) la lámina cambia de espesor:
`εz = −ν (εx + εy) / (1 − ν)`.
"""
deformacion_z_tension_plana(εx::Real, εy::Real, nu::Real) = -nu * (εx + εy) / (1 - nu)

"""
    tension_z_deformacion_plana(sigma_x, sigma_y, nu) -> sigma_z

En deformación plana (εz = 0) aparece la tensión `σz = ν (σx + σy)` (Pa).
"""
tension_z_deformacion_plana(σx::Real, σy::Real, nu::Real) = nu * (σx + σy)

"""
    tensor_estado_plano(tipo, eps_plano, E, nu) -> (sigma, eps)

Completa en 3D (tensores 3×3 en Pa y adimensional) un estado plano dado por
`eps_plano = [εx, εy, γxy]`, con `tipo` `:tension_plana` (σz = 0, εz ≠ 0) o
`:deformacion_plana` (εz = 0, σz ≠ 0). Sirve para calcular los tres valores
principales y comprobar con Mohr qué plano tiene la tangencial máxima.
"""
function tensor_estado_plano(tipo::Symbol, eps_plano::AbstractVector, E::Real, nu::Real)
    length(eps_plano) == 3 || throw(ArgumentError("eps_plano = [εx, εy, γxy]"))
    εx, εy, γ = eps_plano
    σx, σy, τ = matriz_constitutiva(tipo, E, nu) * collect(float.(eps_plano))
    if tipo === :tension_plana
        εz, σz = deformacion_z_tension_plana(εx, εy, nu), 0.0
    elseif tipo === :deformacion_plana
        εz, σz = 0.0, tension_z_deformacion_plana(σx, σy, nu)
    else
        throw(ArgumentError("tipo «$tipo»: usa :tension_plana o :deformacion_plana"))
    end
    σ = [σx τ 0.0; τ σy 0.0; 0.0 0.0 σz]
    ε = [εx γ/2 0.0; γ/2 εy 0.0; 0.0 0.0 εz]
    return (sigma = σ, eps = ε)
end

# region energia
"""
    densidad_energia(σ, ε) -> W

Densidad de energía de deformación (J/m³ = Pa) en régimen elástico lineal:
`W = ½ σ:ε = ½ Σᵢⱼ σᵢⱼ εᵢⱼ`. Es positiva para toda ε ≠ 0 si E > 0 y
−1 < ν < 1/2.
"""
function densidad_energia(σ::AbstractMatrix, ε::AbstractMatrix)
    size(σ) == size(ε) == (3, 3) || throw(ArgumentError("σ y ε deben ser 3×3"))
    return sum(σ .* ε) / 2
end
# endregion energia

end # module
