# Recuperación de esfuerzos internos según ADR-010.
#
# Esfuerzos internos (no acciones nodales), en ejes locales del elemento:
#   N > 0 a tracción;
#   M > 0 si tracciona la fibra inferior (ȳ < 0);
#   V > 0 según +ȳ en la cara de normal +x̄; dM/dx̄ = −V.
# Con Euler–Bernoulli y sin cargas en el vano: N = EA ū′, M = EI v̄″ y
# V = −EI v̄‴, igual que `bar2s` y `beam2s` de CALFEM (sin conversión).

"""
    esfuerzos_barra2d(ex, ey, ue; E, A) -> N::Float64
    esfuerzos_barra2d(ex, ey, ue; E, A, qx, n) -> (x, N)

Esfuerzo axil [N] de una barra articulada plana. Sin cargas en el vano es
constante: N = (EA/L)·(ū_j − ū_i), con ū = T·`ue`
([`transformacion_barra2d`](@ref)). Con una carga axial uniforme `qx` [N/m]
según x̄ (la misma usada en
[`cargas_nodales_equivalentes_barra2d`](@ref)), N varía linealmente y se
devuelve en `n ≥ 2` puntos equidistantes: N(x̄) = (EA/L)(ū_j − ū_i) +
qx (L/2 − x̄), que es exacta.

- `ue = (u_Xi, u_Yi, u_Xj, u_Yj)` [m] en el sistema computacional 2D.
- `E` [Pa], `A` [m²].
- Signo (ADR-010): N > 0 a tracción (la barra se alarga).

Correspondencia con CALFEM: `bar2s(ex, ey, [E A], ed)` (ADR-011).
"""
function esfuerzos_barra2d(ex, ey, ue; E, A, qx = 0.0, n::Union{Nothing,Integer} = nothing)
    (qx isa Real) ||
        throw(ArgumentError("con una carga axial que es función de x̄ solo se dan desplazamientos nodales (contrato N4 §7): esta función solo suma la solución particular de la carga uniforme. El axil en los extremos sale de las acciones de extremo (acciones nodales locales) S̄ = K̄ū − f̄: N(0) = −S̄₁, N(L) = S̄₃ (ADR-010). No omita la carga: N saldría erróneo"))
    length(ue) == 4 || throw(DimensionMismatch("ue debe tener 4 componentes (u_Xi, u_Yi, u_Xj, u_Yj)"))
    isfinite(qx) || throw(ArgumentError("qx debe ser finita"))
    L, _, _ = geometria_barra2d(ex, ey)
    ub = transformacion_barra2d(ex, ey) * ue
    N0 = _positivo("E", E) * _positivo("A", A) / L * (ub[3] - ub[1])
    if n === nothing
        qx == 0 || throw(ArgumentError("con carga axial en el vano N varía a lo largo de la barra: indique n ≥ 2 puntos"))
        return N0
    end
    n >= 2 || throw(ArgumentError("n debe ser al menos 2"))
    x = collect(range(0.0, L; length = n))
    # Solución particular de la barra biempotrada con carga qx uniforme:
    # u_p = qx x(L − x)/(2EA) ⇒ N_p = qx (L/2 − x); dN/dx̄ = −qx (ADR-010).
    N = qx == 0 ? fill(N0, n) : N0 .+ qx .* (L / 2 .- x)
    return (; x, N)
end

"""
    esfuerzos_viga2d(ex, ey, ue; E, A, I, n = 2, qx = 0, qy = 0) -> (x, N, V, M)

Esfuerzos internos de un elemento viga-pórtico plano (Euler–Bernoulli) en
`n ≥ 2` puntos equidistantes de x̄ = 0 (nodo i) a x̄ = L (nodo j).

Con cargas uniformes en el vano `qx`, `qy` [N/m] en **ejes locales** (las
mismas de [`cargas_nodales_equivalentes_viga2d`](@ref)) se suma la solución
particular del elemento biempotrado, u_p = qx x̄(L − x̄)/(2EA) y
v_p = qy x̄²(L − x̄)²/(24EI), nula con sus giros en los extremos:

    N_p = qx (L/2 − x̄),   V_p = qy (L/2 − x̄),   M_p = qy (6x̄² − 6Lx̄ + L²)/12,

que cumplen dN/dx̄ = −qx, dV/dx̄ = −qy y dM/dx̄ = −V (ADR-010). La suma es
exacta para carga uniforme. Sin cargas, el cálculo es exactamente el mismo
que antes (no se suma nada).

# Argumentos

- `ue = (u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j)` [m, rad] en el sistema
  computacional 2D (ADR-012).
- `E` [Pa], `A` [m²], `I` [m⁴].

# Resultado (vectores de longitud `n`)

- `x`: abscisas locales x̄ [m];
- `N` [N] = EA ū′;
- `V` [N] = −EI v̄‴;
- `M` [N·m] = EI v̄″, con v̄ la interpolación de Hermite de
  (v̄_i, φ_i, v̄_j, φ_j) más, si hay carga, la solución particular.
- Sin carga en el vano, N y V son constantes y M lineal; con carga
  uniforme, N y V son lineales y M parabólico.

Signos de ADR-010: N > 0 a tracción; M > 0 si tracciona la fibra ȳ < 0;
V > 0 según +ȳ en la cara de normal +x̄; se cumple dM/dx̄ = −V. Coincide con
`beam2s` de CALFEM en N, V y M. **M depende del sentido i→j**: al invertir
el elemento cambia de signo (N y V se conservan) y la fibra traccionada no
cambia (ADR-012 §4).

Correspondencia con CALFEM: `beam2s(ex, ey, [E A I], ed, eq, n)` (ADR-011).
"""
function esfuerzos_viga2d(ex, ey, ue; E, A, I, n::Integer = 2, qx = 0.0, qy = 0.0)
    (qx isa Real && qy isa Real) ||
        throw(ArgumentError("con cargas repartidas que son función de x̄ solo se dan desplazamientos nodales (contrato N4 §7): esta función solo suma la solución particular de la carga uniforme. Los esfuerzos en los extremos salen de las acciones de extremo (acciones nodales locales) S̄ = K̄ū − f̄ (ADR-010): N(0) = −S̄₁, V(0) = −S̄₂, M(0) = −S̄₃; N(L) = S̄₄, V(L) = S̄₅, M(L) = S̄₆. No omita la carga: M y V saldrían erróneos incluso en los nudos"))
    length(ue) == 6 || throw(DimensionMismatch("ue debe tener 6 componentes (u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j)"))
    n >= 2 || throw(ArgumentError("n debe ser al menos 2"))
    (isfinite(qx) && isfinite(qy)) || throw(ArgumentError("qx y qy deben ser finitas"))
    E = _positivo("E", E); A = _positivo("A", A); I = _positivo("I", I)
    L, _, _ = geometria_barra2d(ex, ey)
    u1, v1, φ1, u2, v2, φ2 = transformacion_viga2d(ex, ey) * ue
    x = collect(range(0.0, L; length = n))
    ξ = x ./ L
    # Derivadas de la interpolación de Hermite v̄(x̄).
    v2d = @. ((-6 + 12ξ) * v1 + L * (-4 + 6ξ) * φ1 + (6 - 12ξ) * v2 + L * (-2 + 6ξ) * φ2) / L^2
    v3d = (12v1 + 6L * φ1 - 12v2 + 6L * φ2) / L^3
    N = fill(E * A * (u2 - u1) / L, n)
    V = fill(-E * I * v3d, n)
    M = E * I .* v2d
    if qx != 0
        N = N .+ qx .* (L / 2 .- x)
    end
    if qy != 0
        V = V .+ qy .* (L / 2 .- x)
        M = M .+ qy .* (6 .* x .^ 2 .- 6L .* x .+ L^2) ./ 12
    end
    return (; x, N, V, M)
end
