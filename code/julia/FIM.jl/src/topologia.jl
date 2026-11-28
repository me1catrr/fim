# Numeración de grados de libertad, topología y ensamblaje.
#
# Convenio (especificación del colector §3.3 y estudio de CALFEM §4):
# - numeración global nodo a nodo, en el orden (u_X, u_Y, φ), base 1;
# - la topología de un elemento es el vector de sus grados de libertad
#   globales (como una fila de `edof` en CALFEM Python, sin número de
#   elemento);
# - `ensamblar!` modifica K (y f) en el sitio, como `assem` de CALFEM Python
#   (la versión MATLAB devuelve una copia).

"""
    numerar_gdl(nnodos, gdl_por_nodo) -> gdl::Matrix{Int}  (nnodos × gdl_por_nodo)

Numeración global de grados de libertad nodo a nodo, base 1:
`gdl[n, k] = (n − 1)·gdl_por_nodo + k`. En el sistema computacional 2D
(ADR-012), con `gdl_por_nodo = 3`, la fila n es (u_X, u_Y, φ) del nodo n.

Correspondencia con CALFEM Python: `create_dofs(nnodos, gdl_por_nodo)`.
"""
function numerar_gdl(nnodos::Integer, gdl_por_nodo::Integer)
    nnodos > 0 || throw(ArgumentError("nnodos debe ser positivo"))
    gdl_por_nodo > 0 || throw(ArgumentError("gdl_por_nodo debe ser positivo"))
    return [(n - 1) * gdl_por_nodo + k for n in 1:nnodos, k in 1:gdl_por_nodo]
end

"""
    gdl_elemento(gdl, nodos; componentes = axes(gdl, 2)) -> Vector{Int}

Topología de un elemento: grados de libertad globales de sus `nodos`
(i, j, …), concatenados nodo a nodo. `componentes` elige qué grados de
libertad de cada nodo intervienen: con `gdl = numerar_gdl(n, 3)`, una barra
articulada usa `componentes = 1:2` (u_X, u_Y) y una viga-pórtico, los tres.

El orden importa: el primer nodo es i y el segundo j, y el eje local x̄ va
de i a j (ADR-010). Al invertirlo cambia el signo de M (ADR-012 §4).
"""
function gdl_elemento(gdl::AbstractMatrix{<:Integer}, nodos; componentes = axes(gdl, 2))
    return [gdl[n, k] for n in nodos for k in componentes]
end

"""
    coordenadas_elemento(coord, nodos) -> (ex, ey)

Coordenadas `ex = [X_i, X_j]` e `ey = [Y_i, Y_j]` [m] de un elemento, a
partir de la matriz `coord` (fila n = (X, Y) del nodo n en el sistema
computacional 2D). Equivale a `coordxtr` de CALFEM para un elemento.
"""
function coordenadas_elemento(coord::AbstractMatrix, nodos)
    size(coord, 2) == 2 || throw(DimensionMismatch("coord debe tener 2 columnas (X₂D, Y₂D)"))
    return (Float64[coord[n, 1] for n in nodos], Float64[coord[n, 2] for n in nodos])
end

"""
    ensamblar!(K, gdl_e, Ke) -> K
    ensamblar!(K, f, gdl_e, Ke, fe) -> (K, f)

Suma la matriz elemental `Ke` (y el vector `fe`) en las posiciones
`gdl_e` de la matriz global `K` (y del vector `f`):
`K[gdl_e, gdl_e] += Ke`, `f[gdl_e] += fe`. Modifica `K` y `f`.

Comprueba que las dimensiones casan y que `gdl_e` no repite grados de
libertad ni se sale de `K`. Un `Ke` de 1×1 sirve para un muelle a tierra en
un solo grado de libertad (por ejemplo, el muelle de giro k_φ).

Correspondencia con CALFEM: `assem(edof, K, Ke, f, fe)` (ADR-011).
"""
function ensamblar!(K::AbstractMatrix, gdl_e::AbstractVector{<:Integer}, Ke::AbstractMatrix)
    n = length(gdl_e)
    size(K, 1) == size(K, 2) || throw(DimensionMismatch("K debe ser cuadrada"))
    size(Ke) == (n, n) ||
        throw(DimensionMismatch("Ke es $(size(Ke, 1))×$(size(Ke, 2)) y el elemento tiene $n grados de libertad"))
    allunique(gdl_e) || throw(ArgumentError("grados de libertad repetidos en el elemento: $gdl_e"))
    all(g -> 1 <= g <= size(K, 1), gdl_e) ||
        throw(BoundsError(K, (gdl_e, gdl_e)))
    @views K[gdl_e, gdl_e] .+= Ke
    return K
end

function ensamblar!(K::AbstractMatrix, f::AbstractVector, gdl_e::AbstractVector{<:Integer},
                    Ke::AbstractMatrix, fe::AbstractVector)
    length(f) == size(K, 1) || throw(DimensionMismatch("f y K tienen tamaños distintos"))
    length(fe) == length(gdl_e) ||
        throw(DimensionMismatch("fe tiene $(length(fe)) componentes y el elemento $(length(gdl_e))"))
    ensamblar!(K, gdl_e, Ke)
    @views f[gdl_e] .+= fe
    return (K, f)
end

"""
    extraer_desplazamientos(gdl_e, u) -> Vector{Float64}
    extraer_desplazamientos(topologia, u) -> Matrix{Float64}

Desplazamientos elementales a partir del vector global `u`: `u[gdl_e]` para
un elemento, o una fila por elemento si `topologia` es una matriz (fila e =
grados de libertad del elemento e).

Correspondencia con CALFEM: `extract_ed(edof, a)` (ADR-011).
"""
extraer_desplazamientos(gdl_e::AbstractVector{<:Integer}, u::AbstractVector) = Float64.(u[gdl_e])
function extraer_desplazamientos(topologia::AbstractMatrix{<:Integer}, u::AbstractVector)
    return Float64[u[topologia[e, k]] for e in axes(topologia, 1), k in axes(topologia, 2)]
end
