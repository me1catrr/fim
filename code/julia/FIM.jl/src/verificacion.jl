# Herramientas de contraste con tolerancias justificadas
# (planificacion/benchmarks.md, «Criterios generales»).

"""
    concuerda(a, b; atol, rtol) -> Bool

`true` si |a − b| ≤ atol + rtol·|b| componente a componente (`b` es la
referencia).

- `atol` puede ser un número o un vector con una cota por componente (por
  ejemplo, la de una magnitud recuperada con cancelación). Debe
  expresarse en las unidades de la magnitud, escalada a su valor
  característico (por ejemplo, rtol·PL³/EI para una flecha).
- `rtol` debe justificarse con el condicionamiento del problema; no se
  recomienda una tolerancia general fija.
"""
function concuerda(a, b; atol, rtol::Real)
    (all(>=(0), atol) && rtol >= 0) ||
        throw(ArgumentError("atol y rtol no pueden ser negativos"))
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

"""
    rtol_resolucion(condicion; operaciones = 50) -> Float64

Tolerancia relativa de contraste de una solución obtenida con `resolver`
frente a una referencia analítica: `10·κ·eps + operaciones·eps`.

- 10·κ·eps: el error relativo de una resolución estable hacia atrás
  (Cholesky) es ≲ κ·eps, con κ el número de condición escalado de la
  rigidez reducida (`diagnosticar_rigidez(K, gdl).condicion`); ×10 de
  margen. Es una cota **en norma y en las variables escaladas**
  (u_i·√K_ii), no componente a componente: por eso el atol se escala con la
  magnitud característica, que cubre las componentes pequeñas.
- `operaciones`·eps: redondeo de la fórmula cerrada de referencia (unas
  decenas de operaciones por defecto).

La tolerancia absoluta debe añadirse aparte, escalada a la magnitud
característica de cada resultado (PL/EA, PL³/EI, P, PL…). Las magnitudes que
se recuperan con cancelación (M y V a partir de los desplazamientos nodales
con las derivadas de Hermite, o F = P − X sen α en B-13) amplifican el error
relativo: hay que multiplicar sus tolerancias por el factor de
amplificación (por ejemplo, `amplificacion_hermite` en
ejemplos/benchmarks_basicos.jl: 7 en B-08 con 1 elemento, ≈ 511 con 4 y
≈ 2743 con 7, porque al acortar los elementos crece la cancelación).
"""
function rtol_resolucion(condicion::Real; operaciones::Integer = 50)
    (isfinite(condicion) && condicion >= 1) ||
        throw(ArgumentError("condicion debe ser finita y ≥ 1 (recibida: $condicion)"))
    return 10 * condicion * eps(Float64) + operaciones * eps(Float64)
end
