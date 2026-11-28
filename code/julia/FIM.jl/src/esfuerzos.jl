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

Esfuerzo axil [N] de una barra articulada plana, constante a lo largo de
la barra (sin cargas en el vano): N = (EA/L)·(ū_j − ū_i), con
ū = T·`ue` ([`transformacion_barra2d`](@ref)).

- `ue = (u_Xi, u_Yi, u_Xj, u_Yj)` [m] en el sistema computacional 2D.
- `E` [Pa], `A` [m²].
- Signo (ADR-010): N > 0 a tracción (la barra se alarga).

Correspondencia con CALFEM: `bar2s(ex, ey, [E A], ed)` (ADR-011).
"""
function esfuerzos_barra2d(ex, ey, ue; E, A)
    length(ue) == 4 || throw(DimensionMismatch("ue debe tener 4 componentes (u_Xi, u_Yi, u_Xj, u_Yj)"))
    L, _, _ = geometria_barra2d(ex, ey)
    ub = transformacion_barra2d(ex, ey) * ue
    return _positivo("E", E) * _positivo("A", A) / L * (ub[3] - ub[1])
end

"""
    esfuerzos_viga2d(ex, ey, ue; E, A, I, n = 2) -> (x, N, V, M)

Esfuerzos internos de un elemento viga-pórtico plano (Euler–Bernoulli, sin
cargas en el vano) en `n ≥ 2` puntos equidistantes de x̄ = 0 (nodo i) a
x̄ = L (nodo j).

# Argumentos

- `ue = (u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j)` [m, rad] en el sistema
  computacional 2D (ADR-012).
- `E` [Pa], `A` [m²], `I` [m⁴].

# Resultado (vectores de longitud `n`)

- `x`: abscisas locales x̄ [m];
- `N` [N] = EA ū′ (constante);
- `V` [N] = −EI v̄‴ (constante);
- `M` [N·m] = EI v̄″ (lineal), con v̄ la interpolación de Hermite de
  (v̄_i, φ_i, v̄_j, φ_j).

Signos de ADR-010: N > 0 a tracción; M > 0 si tracciona la fibra ȳ < 0;
V > 0 según +ȳ en la cara de normal +x̄; se cumple dM/dx̄ = −V. Coincide con
`beam2s` de CALFEM en N, V y M. **M depende del sentido i→j**: al invertir
el elemento cambia de signo (N y V se conservan) y la fibra traccionada no
cambia (ADR-012 §4).

Correspondencia con CALFEM: `beam2s(ex, ey, [E A I], ed, eq, n)` (ADR-011).
"""
function esfuerzos_viga2d(ex, ey, ue; E, A, I, n::Integer = 2)
    length(ue) == 6 || throw(DimensionMismatch("ue debe tener 6 componentes (u_Xi, u_Yi, φ_i, u_Xj, u_Yj, φ_j)"))
    n >= 2 || throw(ArgumentError("n debe ser al menos 2"))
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
    return (; x, N, V, M)
end
