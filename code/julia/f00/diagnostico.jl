# =============================================================================
# F00 · Valores de referencia del diagnóstico y de la recuperación.
#
# Problemas de nivel ERM-I y de álgebra matricial con datos SINTÉTICOS (clase
# SIN, ADR-007). Todo en SI dentro de las funciones; las claves de
# data/referencia/f00.json (code/julia/referencia/generar_f00.jl) llevan la
# unidad de presentación en el sufijo.
#
# Convenio de signos (ADR-010): N > 0 a tracción; M > 0 si tracciona la fibra
# inferior; dM/dx = −V.
#
# Código original de FIM (MIT). Lo prueba code/julia/f00/test/runtests.jl.
# =============================================================================

using LinearAlgebra

"""
    momento_empotramiento_mensula(L, P) -> Float64

Ménsula de longitud `L` (m), empotrada en x = 0 y con carga puntual `P` (N)
hacia abajo en el extremo libre. M(x) = −P (L − x): tracciona la fibra
superior, luego es negativo (ADR-010). Devuelve M(0) en N·m.
"""
momento_empotramiento_mensula(L, P) = -P * L

"""
    momento_maximo_biapoyada(L, P) -> Float64

Viga biapoyada de luz `L` (m) con carga puntual `P` (N) hacia abajo en el
centro. M(L/2) = P L / 4 > 0: tracciona la fibra inferior (ADR-010). N·m.
"""
momento_maximo_biapoyada(L, P) = P * L / 4

"""
    alargamiento_barra(N, L, E, A) -> Float64

Alargamiento ΔL = N L / (E A) (m) de una barra prismática con axil `N` (N),
longitud `L` (m), módulo de Young `E` (Pa) y área `A` (m²).
"""
alargamiento_barra(N, L, E, A) = N * L / (E * A)

"""
    tension_maxima_rectangular(M, b, h) -> Float64

Tensión normal máxima (en valor absoluto, Pa) por flexión simple en una
sección rectangular b × h (m): σ = M (h/2) / I, con I = b h³ / 12.
"""
tension_maxima_rectangular(M, b, h) = abs(M) * (h / 2) / (b * h^3 / 12)

"""
    muelles_en_serie(k1, k2, F) -> Vector{Float64}

Desplazamientos (m) de dos muelles en serie (rigideces `k1`, `k2` en N/m),
el primero anclado y una fuerza `F` (N) en el extremo libre. Resuelve el
sistema K u = f con `\\`, sin calcular la inversa.
"""
function muelles_en_serie(k1, k2, F)
    K = [k1+k2 -k2; -k2 k2]
    f = [0.0, F]
    return K \ f
end

"""
    tensiones_principales_planas(σx, σy, τxy) -> (σ1, σ2, centro, radio)

Tensiones principales en tensión plana a partir del círculo de Mohr (Pa).
"""
function tensiones_principales_planas(σx, σy, τxy)
    c = (σx + σy) / 2
    R = hypot((σx - σy) / 2, τxy)
    return (σ1 = c + R, σ2 = c - R, centro = c, radio = R)
end
