# Resolución del sistema K u = f con condiciones de contorno esenciales,
# por partición y sin inversas, con diagnóstico previo de mecanismos.
#
# Partición: con L = grados de libertad libres y P = prescritos,
#
#     K_LL u_L = f_L − K_LP u_P          (incógnitas: desplazamientos libres)
#     r = K u − f                        (reacciones en P; residuo en L)
#
# Antes de resolver se comprueba (estudio de CALFEM §4 y §5: `solveq` no
# avisa de mecanismos):
#   1. que K es simétrica;
#   2. que ningún grado de libertad libre carece de rigidez (K_ii = 0);
#   3. que K_LL es definida positiva y de rango completo. Se analiza la
#      matriz escalada K̃ = S K_LL S, con S = diag(1/√K_ii) (escalado de
#      Jacobi), que es adimensional aunque K mezcle N/m, N y N·m/rad. Un
#      autovalor de K̃ menor que TOL_RANGO·λ_max indica un mecanismo, y su
#      autovector (devuelto a las variables físicas) lo describe.

using LinearAlgebra

"""
    MecanismoError(mensaje, gdl, modo)

Error que lanza [`resolver`](@ref) cuando la estructura, con su contorno,
es un mecanismo: la rigidez reducida K_LL es singular. `gdl` son los grados
de libertad globales que intervienen en el modo y `modo` sus componentes
(normalizadas a máximo valor absoluto 1; traslaciones y giros en sus
unidades, m y rad).
"""
struct MecanismoError <: Exception
    mensaje::String
    gdl::Vector{Int}
    modo::Vector{Float64}
end
Base.showerror(io::IO, e::MecanismoError) = print(io, "MecanismoError: ", e.mensaje)

# Asimetría relativa admitida. K ensamblada a partir de matrices elementales
# simétricas bit a bit (como las de FIM.jl) es simétrica bit a bit; se deja
# margen para matrices construidas por el usuario con redondeos del orden
# de eps.
const TOL_SIMETRIA = 100 * eps(Float64)

# Umbral de rango para K̃ (adimensional, diagonal unidad, λ ∈ (0, n]).
# Con n·eps el error de redondeo de los autovalores (≈ eps·λ_max) no se
# confunde con un mecanismo; el factor 100 da margen. Un número de condición
# escalado mayor que 1/(100·n·eps) (≈ 10¹³ para n pequeño) se trata como
# mecanismo: con él no queda ninguna cifra fiable en la solución.
_tol_rango(n) = 100 * n * eps(Float64)

"""
    diagnosticar_rigidez(K, gdl_prescritos) -> NamedTuple

Analiza la rigidez reducida a los grados de libertad libres sin resolver.
Devuelve:

- `libres`: grados de libertad libres (ordenados);
- `asimetria`: max|K − Kᵀ| / max|K| (adimensional);
- `sin_rigidez`: libres con K_ii = 0;
- `negativos`: libres con K_ii < 0;
- `autovalores`: autovalores de K̃ = S K_LL S (adimensionales, crecientes);
  vacío si hay grados de libertad sin rigidez o negativos;
- `tol_rango`: umbral de rango usado;
- `rango`: número de autovalores mayores que `tol_rango`·λ_max;
- `condicion`: número de condición escalado κ(K̃) = λ_max/λ_min (`Inf` si es
  singular). Es la cifra que justifica las tolerancias relativas de los
  contrastes: el error relativo de la solución es ≲ κ(K̃)·eps;
- `modos`: matriz cuyas columnas son los modos de mecanismo (en variables
  físicas, normalizados a máximo valor absoluto 1), una por autovalor nulo.
"""
function diagnosticar_rigidez(K::AbstractMatrix, gdl_prescritos::AbstractVector{<:Integer})
    n = size(K, 1)
    size(K, 2) == n || throw(DimensionMismatch("K debe ser cuadrada"))
    all(isfinite, K) || throw(ArgumentError("K contiene valores no finitos"))
    allunique(gdl_prescritos) || throw(ArgumentError("grados de libertad prescritos repetidos: $gdl_prescritos"))
    all(g -> 1 <= g <= n, gdl_prescritos) ||
        throw(ArgumentError("grado de libertad prescrito fuera de 1:$n: $gdl_prescritos"))

    escala = maximum(abs, K; init = 0.0)
    asimetria = escala == 0 ? 0.0 : maximum(abs, K - transpose(K)) / escala
    libres = sort!(setdiff(1:n, gdl_prescritos))
    d = [K[i, i] for i in libres]
    sin_rigidez = libres[d .== 0]
    negativos = libres[d .< 0]
    nl = length(libres)
    tol = _tol_rango(max(nl, 1))
    if nl == 0
        return (; libres, asimetria, sin_rigidez, negativos, autovalores = Float64[],
                tol_rango = tol, rango = 0, condicion = 1.0, modos = zeros(n, 0))
    end
    if !isempty(sin_rigidez) || !isempty(negativos)
        modos = zeros(n, length(sin_rigidez))
        for (c, g) in enumerate(sin_rigidez)
            modos[g, c] = 1.0
        end
        return (; libres, asimetria, sin_rigidez, negativos, autovalores = Float64[],
                tol_rango = tol, rango = nl - length(sin_rigidez), condicion = Inf, modos)
    end
    s = 1 ./ sqrt.(d)
    Kt = Symmetric(s .* K[libres, libres] .* transpose(s))   # K̃ = S K_LL S
    λ, V = eigen(Kt)
    λmax = λ[end]
    nulos = findall(<=(tol * λmax), λ)
    rango = nl - length(nulos)
    condicion = isempty(nulos) ? λmax / λ[1] : Inf
    modos = zeros(n, length(nulos))
    for (c, k) in enumerate(nulos)
        m = s .* V[:, k]                  # vuelta a variables físicas
        m ./= m[argmax(abs.(m))]          # máximo valor absoluto 1, positivo
        modos[libres, c] = m
    end
    return (; libres, asimetria, sin_rigidez, negativos, autovalores = λ,
            tol_rango = tol, rango, condicion, modos)
end

function _describir_modo(modo, umbral = 1e-6)
    partes = String[]
    for g in eachindex(modo)
        abs(modo[g]) > umbral && push!(partes, "gdl $g: $(round(modo[g]; sigdigits = 4))")
    end
    return join(partes, "; ")
end

"""
    resolver(K, f, gdl_prescritos, valores = zeros(length(gdl_prescritos))) -> (u, r)

Resuelve K u = f con desplazamientos prescritos (condiciones de contorno
esenciales) por partición, sin calcular inversas:

    K_LL u_L = f_L − K_LP u_P,    u_P = valores,    r = K u − f.

# Argumentos

- `K` (n×n): rigidez global ensamblada, en el sistema computacional 2D.
- `f` (n): cargas nodales aplicadas [N y N·m], positivas según X₂D, Y₂D y
  el giro antihorario.
- `gdl_prescritos`: grados de libertad con desplazamiento impuesto.
- `valores`: desplazamientos impuestos [m o rad] (cero por defecto).

# Resultado

- `u` (n): desplazamientos y giros nodales [m, rad]. En los prescritos vale
  exactamente `valores`.
- `r` (n): `K u − f`. En los grados de libertad prescritos son las
  **reacciones** (fuerzas y momentos que ejercen los apoyos sobre la
  estructura, con el mismo signo que las cargas); en los libres, el residuo
  de redondeo de las ecuaciones de equilibrio nodal.

# Comprobaciones previas (con mensaje razonado)

1. K simétrica (asimetría relativa ≤ $(TOL_SIMETRIA)): `ArgumentError`.
2. Ningún grado de libertad libre sin rigidez (K_ii = 0): `MecanismoError`
   que lo nombra (por ejemplo, el giro de un nudo al que solo llegan barras
   articuladas, o un muelle de giro k_φ = 0 sin otro elemento que lo
   restrinja).
3. K_LL semidefinida positiva (`ArgumentError` si no) y de rango completo
   (`MecanismoError` con el modo de mecanismo: qué grados de libertad se
   mueven y en qué proporción, de modo que se reconozca el movimiento de
   sólido rígido o la cadena cinemática).

Después factoriza K_LL por Cholesky y resuelve.

Correspondencia con CALFEM: `solveq(K, f, bc)` (ADR-011), que particiona
igual pero no comprueba simetría ni mecanismos.
"""
function resolver(K::AbstractMatrix, f::AbstractVector, gdl_prescritos::AbstractVector{<:Integer},
                  valores::AbstractVector = zeros(length(gdl_prescritos)))
    n = size(K, 1)
    length(f) == n || throw(DimensionMismatch("f tiene $(length(f)) componentes y K es $n×$n"))
    length(valores) == length(gdl_prescritos) ||
        throw(DimensionMismatch("hay $(length(gdl_prescritos)) grados de libertad prescritos y $(length(valores)) valores"))
    all(isfinite, f) || throw(ArgumentError("f contiene valores no finitos"))
    all(isfinite, valores) || throw(ArgumentError("los valores prescritos no son finitos"))

    diag = diagnosticar_rigidez(K, gdl_prescritos)
    diag.asimetria <= TOL_SIMETRIA ||
        throw(ArgumentError("K no es simétrica (asimetría relativa $(diag.asimetria) > $(TOL_SIMETRIA)). " *
                            "Revise las matrices elementales y el ensamblaje."))
    isempty(diag.negativos) ||
        throw(ArgumentError("K_ii < 0 en los grados de libertad $(diag.negativos): K no es semidefinida positiva. " *
                            "Revise E, A, I (deben ser positivos) y los signos de los muelles."))
    if !isempty(diag.sin_rigidez)
        g = diag.sin_rigidez
        throw(MecanismoError(
            "los grados de libertad libres $g no tienen rigidez (K_ii = 0): ningún elemento, muelle " *
            "ni apoyo los restringe, así que pueden moverse sin esfuerzo. Causas habituales: el giro " *
            "de un nudo al que solo llegan barras articuladas, un muelle de giro k_φ = 0 o un " *
            "grado de libertad numerado pero no usado. Prescríbalos o añada la rigidez que falta.",
            g, ones(length(g))))
    end
    if !isempty(diag.autovalores) && diag.autovalores[1] < -diag.tol_rango * diag.autovalores[end]
        throw(ArgumentError("K_LL tiene autovalores negativos: no es semidefinida positiva. " *
                            "Revise las propiedades de los elementos y los muelles."))
    end
    if diag.rango < length(diag.libres)
        nmec = length(diag.libres) - diag.rango
        m = diag.modos[:, 1]
        gm = findall(x -> abs(x) > 1e-6, m)
        throw(MecanismoError(
            "la estructura es un mecanismo: la rigidez reducida K_LL ($(length(diag.libres))×" *
            "$(length(diag.libres))) tiene rango $(diag.rango) ($nmec modo(s) sin rigidez). " *
            "Modo de mecanismo (desplazamientos relativos, máximo 1): $(_describir_modo(m)). " *
            "Es un movimiento posible sin deformar ningún elemento: falta un apoyo, una unión " *
            "rígida o un muelle (por ejemplo, k_φ = 0 en un apoyo articulado sin otro elemento " *
            "que impida el giro).",
            gm, m[gm]))
    end

    libres = diag.libres
    u = zeros(n)
    u[gdl_prescritos] = valores
    rhs = f[libres] - K[libres, gdl_prescritos] * u[gdl_prescritos]
    u[libres] = cholesky(Symmetric(K[libres, libres])) \ rhs
    r = K * u - f
    return (u, r)
end
