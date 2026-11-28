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
  físicas, normalizados a máximo valor absoluto 1), una por autovalor nulo;
- `modo_minimo`: modo del menor autovalor de K̃ (normalizado igual), que
  describe el casi-mecanismo cuando κ es grande; vacío si no se calcula.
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
                tol_rango = tol, rango = 0, condicion = 1.0, modos = zeros(n, 0),
                modo_minimo = Float64[])
    end
    if !isempty(sin_rigidez) || !isempty(negativos)
        modos = zeros(n, length(sin_rigidez))
        for (c, g) in enumerate(sin_rigidez)
            modos[g, c] = 1.0
        end
        return (; libres, asimetria, sin_rigidez, negativos, autovalores = Float64[],
                tol_rango = tol, rango = nl - length(sin_rigidez), condicion = Inf, modos,
                modo_minimo = Float64[])
    end
    s = 1 ./ sqrt.(d)
    Kt = Symmetric(s .* K[libres, libres] .* transpose(s))   # K̃ = S K_LL S
    λ, V = eigen(Kt)
    λmax = λ[end]
    nulos = findall(<=(tol * λmax), λ)
    rango = nl - length(nulos)
    condicion = isempty(nulos) ? λmax / λ[1] : Inf
    function fisico(k)
        m = zeros(n)
        m[libres] = s .* V[:, k]          # vuelta a variables físicas
        m ./= m[argmax(abs.(m))]          # máximo valor absoluto 1, positivo
        return m
    end
    modos = zeros(n, length(nulos))
    for (c, k) in enumerate(nulos)
        modos[:, c] = fisico(k)
    end
    return (; libres, asimetria, sin_rigidez, negativos, autovalores = λ,
            tol_rango = tol, rango, condicion, modos, modo_minimo = fisico(1))
end

# Umbral de aviso por mal condicionamiento: con κ(K̃) > 10⁸ se pierden más
# de la mitad de las 16 cifras de Float64 (casi mecanismo).
const CONDICION_AVISO = 1e8

const _COMPONENTES = Dict(2 => ("u_X", "u_Y"), 3 => ("u_X", "u_Y", "φ"))

# «(nudo n, u_Y)» a partir de la numeración `gdl` (numerar_gdl), o «gdl g».
function _nombre_gdl(g, gdl)
    gdl === nothing && return "gdl $g"
    idx = findfirst(==(g), gdl)
    idx === nothing && return "gdl $g"
    n, k = Tuple(idx)
    comps = get(_COMPONENTES, size(gdl, 2), nothing)
    return "nudo $n, " * (comps === nothing ? "componente $k" : comps[k])
end

function _componentes_modo(modo, gdl; umbral = 1e-6)
    partes = String[]
    for g in eachindex(modo)
        abs(modo[g]) > umbral &&
            push!(partes, "($(_nombre_gdl(g, gdl))): $(round(modo[g]; sigdigits = 4))")
    end
    return join(partes, "; ")
end

_formato(x) = string(round(x; sigdigits = 4) + 0.0)   # sin «-0.0»

"""
    identificar_modo(modo, gdl, coord) -> NamedTuple

Reconoce un modo de mecanismo de sólido rígido en el sistema computacional
2D, con grados de libertad (u_X, u_Y, φ) por nudo (`gdl = numerar_gdl(n, 3)`)
y coordenadas `coord` (fila = (X, Y) del nudo).

- **Traslación rígida:** φ = 0 y el mismo (u_X, u_Y) en todos los nudos que
  se mueven.
- **Giro rígido** de ángulo θ alrededor de (X₀, Y₀): φ = θ en todos los nudos
  que se mueven y u = θ·(−(Y − Y₀), X − X₀). El centro se obtiene de cada nudo
  como (X − u_Y/θ, Y + u_X/θ) y debe coincidir en todos.

Devuelve `(tipo, nudos, centro, nudo_centro, texto)`, con `tipo` igual a
`:traslacion`, `:giro` o `:otro` (cadena cinemática que no es un movimiento
rígido del conjunto). Los nudos que no se mueven (todas sus componentes
nulas) no cuentan.
"""
function identificar_modo(modo::AbstractVector, gdl::AbstractMatrix{<:Integer}, coord::AbstractMatrix;
                          tol::Real = 1e-6)
    size(gdl, 2) == 3 || throw(ArgumentError("identificar_modo necesita 3 gdl por nudo (u_X, u_Y, φ)"))
    escala = maximum(abs, modo)
    t = tol * escala
    nudos = [n for n in axes(gdl, 1) if any(abs(modo[g]) > t for g in gdl[n, :])]
    otro = (tipo = :otro, nudos = nudos, centro = nothing, nudo_centro = nothing,
            texto = "cadena cinemática de los nudos $(join(nudos, ", ")) (no es un movimiento rígido del conjunto)")
    isempty(nudos) && return otro
    φ = [modo[gdl[n, 3]] for n in nudos]
    ux = [modo[gdl[n, 1]] for n in nudos]
    uy = [modo[gdl[n, 2]] for n in nudos]
    if all(abs.(φ) .<= t)
        if all(abs.(ux .- ux[1]) .<= t) && all(abs.(uy .- uy[1]) .<= t)
            d = (ux[1], uy[1]) ./ hypot(ux[1], uy[1])
            return (tipo = :traslacion, nudos = nudos, centro = nothing, nudo_centro = nothing,
                    texto = "traslación rígida de los nudos $(join(nudos, ", ")) según ($(_formato(d[1])), $(_formato(d[2])))")
        end
        return otro
    end
    θ = φ[argmax(abs.(φ))]
    all(abs.(φ .- θ) .<= t) || return otro
    centros = [(coord[n, 1] - uy[i] / θ, coord[n, 2] + ux[i] / θ) for (i, n) in enumerate(nudos)]
    lref = max(maximum(abs, coord), 1.0)
    c0 = centros[1]
    all(c -> hypot(c[1] - c0[1], c[2] - c0[2]) <= tol * lref * 10, centros) || return otro
    nc = findfirst(n -> hypot(coord[n, 1] - c0[1], coord[n, 2] - c0[2]) <= tol * lref * 10, axes(coord, 1))
    donde = nc === nothing ? "del punto ($(_formato(c0[1])), $(_formato(c0[2])))" :
            "del nudo $nc ($(_formato(coord[nc, 1])), $(_formato(coord[nc, 2])))"
    return (tipo = :giro, nudos = nudos, centro = c0, nudo_centro = nc,
            texto = "giro rígido de los nudos $(join(nudos, ", ")) alrededor $donde")
end

function _consejo(id)
    id === nothing && return "Revise apoyos, articulaciones y muelles: falta impedir ese movimiento."
    if id.tipo === :giro
        quien = id.nudo_centro === nothing ? "de ese punto" : "del nudo $(id.nudo_centro)"
        return "Falta impedir el giro alrededor $quien: un empotramiento, un muelle de giro " *
               "con rigidez positiva o un elemento o apoyo que triangule la estructura."
    elseif id.tipo === :traslacion
        return "Falta un apoyo que impida esa traslación."
    end
    return "Es una cadena cinemática: revise las articulaciones y los apoyos de esos nudos."
end

function _describir(modo, gdl, coord)
    id = (gdl === nothing || coord === nothing || size(gdl, 2) != 3) ? nothing :
         identificar_modo(modo, gdl, coord)
    cabecera = id === nothing ? "" : id.texto * ". "
    return cabecera * "Componentes (máximo 1): " * _componentes_modo(modo, gdl) * ". " * _consejo(id)
end

"""
    resolver(K, f, gdl_prescritos, valores = zeros(length(gdl_prescritos));
             gdl = nothing, coord = nothing) -> (u, r)

Resuelve K u = f con desplazamientos prescritos (condiciones de contorno
esenciales) por partición, sin calcular inversas:

    K_LL u_L = f_L − K_LP u_P,    u_P = valores,    r = K u − f.

# Argumentos

- `K` (n×n): rigidez global ensamblada, en el sistema computacional 2D.
- `f` (n): cargas nodales aplicadas [N y N·m], positivas según X₂D, Y₂D y
  el giro antihorario.
- `gdl_prescritos`: grados de libertad con desplazamiento impuesto.
- `valores`: desplazamientos impuestos [m o rad] (cero por defecto).
- `gdl`, `coord` (opcionales): numeración (`numerar_gdl`) y coordenadas
  nodales. Solo sirven para explicar un mecanismo con nudos y componentes
  («nudo 2, u_Y») y reconocer el movimiento (traslación o giro rígido
  alrededor de un nudo; [`identificar_modo`](@ref)).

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
   (`MecanismoError` que describe cada modo de mecanismo: qué grados de
   libertad se mueven, en qué proporción y, con `gdl` y `coord`, qué
   movimiento es y qué falta para impedirlo).
4. Si κ(K̃) > $(CONDICION_AVISO) avisa (`@warn`) de casi-mecanismo, con el
   modo del menor autovalor: la solución pierde ≈ log₁₀ κ cifras.

Después factoriza K_LL por Cholesky y resuelve.

Correspondencia con CALFEM: `solveq(K, f, bc)` (ADR-011), que particiona
igual pero no comprueba simetría ni mecanismos.
"""
function resolver(K::AbstractMatrix, f::AbstractVector, gdl_prescritos::AbstractVector{<:Integer},
                  valores::AbstractVector = zeros(length(gdl_prescritos));
                  gdl = nothing, coord = nothing)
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
        nombres = join(("(" * _nombre_gdl(x, gdl) * ")" for x in g), ", ")
        throw(MecanismoError(
            "grados de libertad libres sin rigidez (K_ii = 0): $nombres [gdl $g]. Ningún " *
            "elemento, muelle ni apoyo los restringe, así que pueden moverse sin esfuerzo. " *
            "Causas habituales: el giro de un nudo al que solo llegan barras articuladas o un " *
            "grado de libertad numerado pero no usado. Prescríbalos o añada la rigidez que falta.",
            g, ones(length(g))))
    end
    if !isempty(diag.autovalores) && diag.autovalores[1] < -diag.tol_rango * diag.autovalores[end]
        throw(ArgumentError("K_LL tiene autovalores negativos: no es semidefinida positiva. " *
                            "Revise las propiedades de los elementos y los muelles."))
    end
    if diag.rango < length(diag.libres)
        nl = length(diag.libres)
        nmec = nl - diag.rango
        descr = String[]
        for c in 1:min(nmec, 3)
            push!(descr, "Modo $c: " * _describir(diag.modos[:, c], gdl, coord))
        end
        nmec > 3 && push!(descr, "(y $(nmec - 3) modo(s) más)")
        m = diag.modos[:, 1]
        gm = findall(x -> abs(x) > 1e-6, m)
        throw(MecanismoError(
            "la estructura es un mecanismo: la rigidez reducida K_LL ($nl×$nl) tiene rango " *
            "$(diag.rango), con $nmec modo(s) que no deforman ningún elemento. " * join(descr, " "),
            gm, m[gm]))
    end
    if diag.condicion > CONDICION_AVISO
        @warn "Rigidez reducida mal condicionada (casi mecanismo): κ(K̃) = " *
              "$(round(diag.condicion; sigdigits = 3)); la solución pierde ≈ " *
              "$(round(Int, log10(diag.condicion))) de las 16 cifras. Modo del menor autovalor: " *
              _describir(diag.modo_minimo, gdl, coord)
    end

    libres = diag.libres
    u = zeros(n)
    u[gdl_prescritos] = valores
    rhs = f[libres] - K[libres, gdl_prescritos] * u[gdl_prescritos]
    u[libres] = cholesky(Symmetric(K[libres, libres])) \ rhs
    r = K * u - f
    return (u, r)
end
