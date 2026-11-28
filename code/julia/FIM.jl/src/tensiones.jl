# Tensiones, deformaciones y relaciones constitutivas de un sólido elástico
# lineal e isótropo en un punto (F01; hito N1b de la oleada 1).
#
# Hipótesis:
# - pequeños desplazamientos y pequeñas deformaciones (|∂uᵢ/∂xⱼ| ≪ 1);
# - material homogéneo, isótropo y elástico lineal (Hooke generalizada);
# - tensor de tensiones simétrico (sin pares distribuidos).
#
# Unidades (SI coherente, especificación del colector §2): tensiones y
# módulos en Pa; longitudes y desplazamientos en m; deformaciones
# adimensionales (m/m); giros en rad; densidad de energía en J/m³ (= Pa).
# Ninguna función convierte unidades: quien llama pasa SI.
#
# Convenios (convenio-signos.md §1; CONVENCIONES.tensiones):
# - tracción positiva; σ[i,j] es la componente según j sobre el plano de
#   normal i, positiva si apunta en el sentido positivo del eje en la cara
#   de normal exterior positiva; con σ simétrica, t = σ n (Cauchy);
# - ε es la parte simétrica del gradiente de desplazamientos; distorsiones
#   ingenieriles γᵢⱼ = 2εᵢⱼ (i ≠ j);
# - Voigt (orden de `hooke` de CALFEM): [εx, εy, εz, γxy, γxz, γyz] y
#   [σx, σy, σz, τxy, τxz, τyz]; en los estados planos, [εx, εy, γxy] y
#   [σx, σy, τxy];
# - valores principales λ₁ ≥ λ₂ ≥ λ₃;
# - cambio de base: Q tiene por filas los vectores de la nueva base escritos
#   en la antigua; A' = Q A Qᵀ;
# - (x, y, z) son ejes cartesianos del punto material declarados en cada
#   problema; no se mezclan con el sistema global físico, el computacional
#   2D ni el local de barra (ADR-012) sin declarar la transformación.
#
# Procedencia:
# - Integrado de la propuesta de la línea F01 `TensionesF01` (me1catrr/fim,
#   PR #3, rama feat/f01-propuesta-tensiones, commit
#   50cbdfe5e83e321bdaf2f5d847511f514047188c,
#   code/julia/propuestas/f01/src/TensionesF01.jl). En la integración
#   (165ad06) el código de las funciones no cambió; se suprimieron el módulo
#   propio y sus exportaciones, que pasan a FIM. Los cambios posteriores de
#   la revisión se enumeran más abajo.
# - Las funciones del tensor de tensiones de esa propuesta se adaptaron de
#   me1catrr/resistencia, commit 3b2d487a5d065c80adf300a224f02261cb1ee3df,
#   Resistencia.jl/src/Tensiones.jl (MIT, © 2026 Rafael Castro Triguero):
#   SI en lugar de MPa·mm y nombres de ADR-011.
# - Cambios de la línea Núcleo tras la revisión científica de N1b (#6):
#   `es_simetrica` → `es_tensor_simetrico` y `normalizar` → `vector_unitario`
#   (nombres específicos, H-11); `es_ortogonal(Q; atol)` en lugar de `rtol`
#   (la tolerancia es absoluta, H-12); mensajes de `comprobar_elasticas` para
#   ν = 1/2 y ν > 1/2 (H-01); validación de entradas en las funciones fuera
#   del plano y de Voigt (H-06); unidades en los docstrings (H-08).
#
# Tolerancias internas (H-09). Son umbrales de validación de entradas o de
# decisión, no tolerancias de verificación:
# - `es_tensor_simetrico(A; rtol = 1e-12)`: |A − Aᵀ|máx ≤ rtol·|A|máx,
#   relativa a la mayor componente;
# - `es_ortogonal(Q; atol = 1e-12)`: |Q Qᵀ − I|máx ≤ atol, absoluta porque
#   Q Qᵀ − I es adimensional y de orden 1;
# - `distorsion_angular`: |n̂·m̂| ≤ 1e-12 entre vectores unitarios;
# - `principales`: una componente de un vector propio unitario se toma como
#   no nula si |vᵢ| > 1e-12 (para fijar el signo del vector);
# - `principales_cubica`: si J₂ ≤ 1e-28·escala² (√J₂ ≤ 10⁻¹⁴·escala, con
#   escala la mayor componente de A), el desviador es ruido de redondeo y el
#   tensor se trata como esférico.
# Todas dejan pasar el redondeo de unas pocas operaciones (≈ 10·eps ≈
# 2·10⁻¹⁵) con un margen de ≈ 450, y rechazan errores reales de datos.

using LinearAlgebra

# ---------------------------------------------------------------------------
# Tensor de tensiones en un punto (previo: ERM-I y Bloque II; aquí, verificación)
# ---------------------------------------------------------------------------

"""
    es_tensor_simetrico(A; rtol = 1e-12) -> Bool

¿`A` es un tensor de 2.º orden 3×3 simétrico? La tolerancia es relativa a la
mayor componente (sin suelo absoluto): vale igual para tensiones en Pa
(≈ 10⁸) que para deformaciones (adimensionales, ≈ 10⁻³).
"""
function es_tensor_simetrico(A::AbstractMatrix; rtol = 1e-12)
    size(A) == (3, 3) || return false
    escala = maximum(abs, A)
    escala == 0 && return true
    return maximum(abs, A - A') <= rtol * escala
end

"""
    vector_unitario(n) -> n̂

Vector unitario (adimensional) de la dirección `n` (3 componentes, en
cualquier unidad). Falla con un mensaje si `n` es nulo.
"""
function vector_unitario(n::AbstractVector)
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
    es_tensor_simetrico(σ) || throw(ArgumentError("σ debe ser simétrica (sin pares distribuidos)"))
    return σ * vector_unitario(n)
end

"""
    componentes_plano(σ, n) -> (t, sigma_n, tau, tau_vec)

Descompone `t = σ n̂` en la componente normal `sigma_n = t·n̂` (positiva a
tracción) y la tangencial `tau_vec = t − sigma_n n̂`, de módulo `tau ≥ 0`. Pa.
"""
function componentes_plano(σ::AbstractMatrix, n::AbstractVector)
    n̂ = vector_unitario(n)
    t = vector_tension(σ, n̂)
    σn = dot(t, n̂)
    τvec = t - σn * n̂
    return (t = t, sigma_n = σn, tau = norm(τvec), tau_vec = τvec)
end
# endregion traccion

"""
    matriz_rotacion_ejes(eje, θ) -> Q

`Q` (adimensional) para **girar los ejes** un ángulo `θ` (rad) alrededor de
`eje` (regla de la mano derecha). Las filas de `Q` son los nuevos ejes en la
base antigua.
Para `eje = (0, 0, 1)`: `Q = [c s 0; −s c 0; 0 0 1]`.
"""
function matriz_rotacion_ejes(eje::AbstractVector, θ::Real)
    k = vector_unitario(eje)
    K = [0 -k[3] k[2]; k[3] 0 -k[1]; -k[2] k[1] 0]
    R = cos(θ) * I + sin(θ) * K + (1 - cos(θ)) * (k * k')   # rotación activa (Rodrigues)
    return Matrix(R')                                        # Q = Rᵀ
end

"""
    es_ortogonal(Q; atol = 1e-12, propia = false) -> Bool

¿`Q` (3×3, adimensional) es ortogonal, |Q Qᵀ − I|máx ≤ `atol`? La tolerancia
es absoluta porque Q Qᵀ − I es adimensional y de orden 1. Con
`propia = true` exige además `det Q = +1` (rotación, sin reflexión).
"""
function es_ortogonal(Q::AbstractMatrix; atol = 1e-12, propia = false)
    size(Q) == (3, 3) || return false
    ok = maximum(abs, Q * Q' - I) <= atol
    return propia ? (ok && det(Q) > 0) : ok
end

"""
    rotar_tensor(A, Q) -> A'

Componentes del tensor simétrico de 2.º orden `A` (tensiones o deformaciones)
en la base cuyas filas son las de `Q`: `A' = Q A Qᵀ`, en las mismas unidades
que `A` (Pa o adimensional).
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
`Q A Qᵀ = diag(valores)`. Los valores tienen las unidades de `A` (Pa o
adimensional) y los vectores son adimensionales. Con valores repetidos, las
direcciones de ese subespacio no son únicas.
"""
function principales(A::AbstractMatrix)
    es_tensor_simetrico(A) || throw(ArgumentError("el tensor debe ser simétrico"))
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
`λ³ − I1 λ² + I2 λ − I3 = 0`. No dependen de los ejes. Para tensiones, en
Pa, Pa² y Pa³; para deformaciones, adimensionales.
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
invariantes `J2 = ½ S:S`, `J3 = det S` (unidades de `A`, al cuadrado y al
cubo).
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

"""Tensión tangencial máxima absoluta `(λ₁ − λ₃)/2` (Pa): radio del círculo grande."""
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

Alargamiento unitario (adimensional) de una fibra de dirección `n`:
`ε_n = n̂ᵀ ε n̂` (positivo si se alarga).
"""
alargamiento_unitario(ε::AbstractMatrix, n::AbstractVector) =
    (n̂ = vector_unitario(n); dot(n̂, ε * n̂))

"""
    distorsion_angular(ε, n, m) -> γ_nm

Distorsión angular **ingenieril** entre dos fibras ortogonales `n` y `m`:
`γ = 2 n̂ᵀ ε m̂` (rad), positiva si el ángulo recto entre ellas disminuye.
"""
function distorsion_angular(ε::AbstractMatrix, n::AbstractVector, m::AbstractVector)
    n̂, m̂ = vector_unitario(n), vector_unitario(m)
    abs(dot(n̂, m̂)) <= 1e-12 || throw(ArgumentError("n y m deben ser ortogonales"))
    return 2 * dot(n̂, ε * m̂)
end

"""
    deformacion_volumetrica(ε) -> e

Variación unitaria de volumen (adimensional) en pequeñas deformaciones:
`e = tr ε`.
"""
deformacion_volumetrica(ε::AbstractMatrix) = tr(ε)
# endregion deformaciones

"""
    deformaciones_roseta_rectangular(ε_a, ε_b, ε_c) -> (eps_x, eps_y, gamma_xy)

Roseta rectangular de tres galgas a 0°, 45° y 90° del eje x, en una superficie
plana. Cada galga mide `ε(θ) = εx cos²θ + εy sen²θ + γxy senθ cosθ`, luego
`εx = ε_a`, `εy = ε_c`, `γxy = 2 ε_b − ε_a − ε_c` (todo adimensional; γ en
rad).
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
con `E > 0`; `−1 < nu < 1/2` (adimensional), para que la energía de
deformación sea definida positiva (G > 0 y K > 0). Si `E < 1` y `nu > 1`, lo
más probable es que se hayan intercambiado los argumentos.

La cota sobre ν es una propiedad del **material** y se exige en cualquier
estado (también en tensión plana, aunque allí D sea finita con ν = 1/2): el
mismo material, sometido a una presión hidrostática, debe tener K > 0.
"""
function comprobar_elasticas(E::Real, nu::Real)
    if E < 1 && nu > 1
        throw(ArgumentError("E = $E Pa y ν = $nu: ¿has intercambiado E y ν? " *
                            "El orden es (E, ν), con E en Pa y ν adimensional"))
    end
    E > 0 || throw(ArgumentError("E = $E Pa: el módulo de elasticidad debe ser positivo"))
    _comprobar_nu(nu)
    return nothing
end

function _comprobar_nu(nu::Real)
    if nu == 0.5
        throw(ArgumentError("ν = 1/2: material incompresible (K = E/(3(1 − 2ν)) y λ infinitos). " *
                            "La elasticidad lineal en desplazamientos no lo admite; con ν → 1/2 " *
                            "aparece el bloqueo volumétrico. Use ν < 1/2."))
    elseif nu > 0.5
        throw(ArgumentError("ν = $nu > 1/2: K = E/(3(1 − 2ν)) < 0, el material no sería estable " *
                            "(una dilatación volumétrica liberaría energía). Use −1 < ν < 1/2. " *
                            "La cota es del material y vale también en tensión plana."))
    elseif !(nu > -1)
        throw(ArgumentError("ν = $nu ≤ −1: G = E/(2(1 + ν)) ≤ 0 y la energía de deformación no sería " *
                            "positiva. Use −1 < ν < 1/2."))
    end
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

"""
Módulo de compresibilidad `K = E / (3(1 − 2ν))` (Pa): `p = −K tr ε`, con
`p = −tr σ / 3` la presión media (Pa, positiva en compresión) y `tr ε` la
variación unitaria de volumen (adimensional).
"""
function modulo_volumetrico(E::Real, nu::Real)
    comprobar_elasticas(E, nu)
    return E / (3 * (1 - 2nu))
end

"""
    modulos_desde_lame(lambda, mu) -> (E, nu)

Operación inversa de `constantes_lame`: `E = μ(3λ + 2μ)/(λ + μ)` (Pa),
`ν = λ / (2(λ + μ))` (adimensional), con `λ` y `μ` en Pa.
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
    es_tensor_simetrico(ε) || throw(ArgumentError("ε debe ser simétrico"))
    λ, μ = constantes_lame(E, nu)
    return λ * tr(ε) * Matrix(1.0I, 3, 3) + 2μ * ε
end

"""
    deformacion_desde_tension(σ, E, nu) -> ε

Forma inversa (flexibilidad): `ε = ((1 + ν) σ − ν tr(σ) I) / E`, con `σ` y
`E` en Pa y `ε` adimensional.
"""
function deformacion_desde_tension(σ::AbstractMatrix, E::Real, nu::Real)
    es_tensor_simetrico(σ) || throw(ArgumentError("σ debe ser simétrico"))
    comprobar_elasticas(E, nu)
    return ((1 + nu) * σ - nu * tr(σ) * Matrix(1.0I, 3, 3)) / E
end
# endregion hooke

"""
    voigt_deformacion(ε) -> [εx, εy, εz, γxy, γxz, γyz]

Notación de Voigt con distorsiones **ingenieriles** (`γ = 2 εᵢⱼ`).
`ε` es un tensor simétrico 3×3 (adimensional); γ en rad.
"""
function voigt_deformacion(ε::AbstractMatrix)
    es_tensor_simetrico(ε) || throw(ArgumentError("ε debe ser un tensor simétrico 3×3"))
    return [ε[1, 1], ε[2, 2], ε[3, 3], 2ε[1, 2], 2ε[1, 3], 2ε[2, 3]]
end

"""
    voigt_tension(σ) -> [σx, σy, σz, τxy, τxz, τyz]

`σ` es un tensor simétrico 3×3 en Pa; el resultado, en Pa.
"""
function voigt_tension(σ::AbstractMatrix)
    es_tensor_simetrico(σ) || throw(ArgumentError("σ debe ser un tensor simétrico 3×3"))
    return [σ[1, 1], σ[2, 2], σ[3, 3], σ[1, 2], σ[1, 3], σ[2, 3]]
end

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
`εz = −ν (εx + εy) / (1 − ν)` (deformaciones adimensionales). Exige
−1 < ν < 1/2.
"""
function deformacion_z_tension_plana(εx::Real, εy::Real, nu::Real)
    _comprobar_nu(nu)
    return -nu * (εx + εy) / (1 - nu)
end

"""
    tension_z_deformacion_plana(sigma_x, sigma_y, nu) -> sigma_z

En deformación plana (εz = 0) aparece la tensión `σz = ν (σx + σy)` (Pa).
Exige −1 < ν < 1/2.
"""
function tension_z_deformacion_plana(σx::Real, σy::Real, nu::Real)
    _comprobar_nu(nu)
    return nu * (σx + σy)
end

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
`W = ½ σ:ε = ½ Σᵢⱼ σᵢⱼ εᵢⱼ`, con σ en Pa y ε adimensional. Es positiva para
toda ε ≠ 0 **solo si σ y ε están relacionadas por la ley constitutiva**
(σ = D ε) de un material con E > 0 y −1 < ν < 1/2; con una pareja σ, ε
cualquiera, σ:ε puede tener cualquier signo.
"""
function densidad_energia(σ::AbstractMatrix, ε::AbstractMatrix)
    size(σ) == size(ε) == (3, 3) || throw(ArgumentError("σ y ε deben ser 3×3"))
    return sum(σ .* ε) / 2
end
# endregion energia
