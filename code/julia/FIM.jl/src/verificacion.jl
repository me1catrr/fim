# Herramientas de contraste con tolerancias justificadas
# (planificacion/benchmarks.md, «Criterios generales»).

"""
    concuerda(a, b; atol, rtol) -> Bool

`true` si |a − b| ≤ atol + rtol·|b| componente a componente (`b` es la
referencia). `atol` debe expresarse en las unidades de la magnitud, escalada
a su valor característico (por ejemplo, rtol·PL³/EI para una flecha), y
`rtol` debe justificarse con el condicionamiento del problema; no se
recomienda una tolerancia general fija.
"""
function concuerda(a, b; atol::Real, rtol::Real)
    (atol >= 0 && rtol >= 0) || throw(ArgumentError("atol y rtol no pueden ser negativos"))
    size(a) == size(b) || throw(DimensionMismatch("tamaños distintos: $(size(a)) y $(size(b))"))
    return all(abs.(a .- b) .<= atol .+ rtol .* abs.(b))
end

"""
    cota_residuo(K, u, f; factor = 10) -> Vector{Float64}

Cota, componente a componente, del residuo admisible de K u − f tras una
resolución estable hacia atrás:

    |K u − f|_i ≤ factor · n · eps · ((|K| |u|)_i + |f_i|).

Es dimensionalmente coherente (cada componente en las unidades de su
ecuación: N o N·m) y no depende de una tolerancia arbitraria. Sirve para
comprobar el equilibrio nodal en los grados de libertad libres y, sumando
las cotas, el equilibrio global.
"""
function cota_residuo(K::AbstractMatrix, u::AbstractVector, f::AbstractVector; factor::Real = 10)
    n = size(K, 1)
    return factor * n * eps(Float64) .* (abs.(K) * abs.(u) .+ abs.(f))
end
