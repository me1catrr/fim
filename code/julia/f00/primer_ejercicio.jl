# =============================================================================
# F00 · Primer ejercicio Julia: equilibrio de un nudo con dos barras articuladas.
#
# Modelo (hipótesis docentes, HIP):
#   - Barras rectas, articuladas en ambos extremos y sin cargas intermedias:
#     solo transmiten esfuerzo axil N (ADR-010: N > 0 a tracción).
#   - Pequeños desplazamientos: el equilibrio se plantea en la geometría inicial.
#   - Anclajes A y B: articulaciones fijas (condiciones esenciales); se
#     desprecia el peso propio de las barras.
#   - Plano computacional 2D (ADR-012): X horizontal hacia la derecha, Y
#     vertical hacia arriba.
#   - Unidades SI coherentes: N y m (las conversiones se hacen fuera).
#
# Equilibrio del nudo C: la barra e tira del nudo hacia su otro extremo con una
# fuerza N_e · ê_e, donde ê_e es el vector unitario de C hacia ese extremo. Con
# una fuerza exterior F en el nudo,
#
#     Σ_e N_e ê_e + F = 0   ⟺   A · N = −F,   A = [ê_1 ê_2]  (2 × 2).
#
# Las columnas de A son unitarias, así que det(A) = sen(ángulo entre barras):
# si las barras son colineales, A es singular y el nudo es un MECANISMO.
#
# Código original de FIM (MIT). Lo prueba code/julia/f00/test/runtests.jl.
# =============================================================================

#region equilibrio
using LinearAlgebra   # norm y det

"""
    vector_unitario(desde, hasta) -> Vector{Float64}

Vector unitario que va del punto `desde` al punto `hasta` (coordenadas en m).
"""
function vector_unitario(desde, hasta)
    d = hasta .- desde
    L = norm(d)
    L > 0 || throw(ArgumentError("los dos puntos coinciden: la barra tiene longitud nula"))
    return d ./ L
end

"""
    matriz_equilibrio_nudo(nudo, extremos) -> Matrix{Float64}

Matriz A (2 × n) cuya columna e es el vector unitario del `nudo` hacia el
otro extremo de la barra e. `extremos` es un vector de puntos (m).
"""
function matriz_equilibrio_nudo(nudo, extremos)
    return reduce(hcat, [vector_unitario(nudo, p) for p in extremos])
end

"""
    esfuerzos_nudo(nudo, extremos, fuerza) -> Vector{Float64}

Axiles N (N; positivos a tracción, según el convenio de signos del curso) de las dos barras que concurren en
`nudo`, cargado con la fuerza exterior `fuerza` = (F_X, F_Y) en N. Resuelve
A · N = −F con `\\` (sin calcular la inversa). Lanza un error razonado si las
barras son colineales (mecanismo).
"""
function esfuerzos_nudo(nudo, extremos, fuerza)
    A = matriz_equilibrio_nudo(nudo, extremos)
    size(A) == (2, 2) || throw(ArgumentError("el nudo plano isostático necesita exactamente dos barras"))
    # det(A) = sen(ángulo entre las barras), porque las columnas son unitarias.
    # Por debajo de 1e-10 rad las barras son colineales a efectos prácticos.
    if abs(det(A)) < 1e-10
        throw(ArgumentError("mecanismo: las dos barras son colineales y no pueden " *
                            "equilibrar una fuerza perpendicular a ellas (A es singular)"))
    end
    return A \ (-collect(float.(fuerza)))
end
#endregion

#region tension
"""
    tension_normal(N, area) -> Float64

Tensión normal media σ = N / A (Pa) en una barra con axil `N` (N) y área
`area` (m²). Hereda el signo de N: positiva a tracción.
"""
tension_normal(N, area) = N / area
#endregion

#region datos
"""
    datos_primer_ejercicio() -> NamedTuple

Datos SINTÉTICOS (clase SIN: inventados para el ejercicio) del primer ejercicio, en SI. Un brazo
horizontal (barra 1, de C a A) y un tirante inclinado (barra 2, de C a B),
ambos anclados en una pared vertical; carga vertical P hacia abajo en C.
"""
function datos_primer_ejercicio()
    L = 2.0                 # m, longitud del brazo (SIN)
    h = 1.5                 # m, altura del anclaje del tirante sobre A (SIN)
    P = 10.0e3              # N, carga vertical en el nudo C (SIN)
    area_tirante = 200e-6   # m², área del tirante (SIN)
    A = [0.0, 0.0]          # anclaje del brazo
    B = [0.0, h]            # anclaje del tirante
    C = [L, 0.0]            # nudo cargado
    return (; L, h, P, area_tirante, A, B, C, fuerza = [0.0, -P])
end
#endregion

#region verificacion
"""
    residuo_equilibrio(nudo, extremos, fuerza, N) -> Vector{Float64}

Residuo A · N + F (N), que debe ser nulo salvo errores de redondeo.

Usa la misma matriz A que `esfuerzos_nudo`: detecta errores al resolver (por
ejemplo, olvidar el signo de −F), pero no errores de formulación (unitarios
mal orientados). Para eso hace falta un contraste independiente, como la
solución manual.
"""
function residuo_equilibrio(nudo, extremos, fuerza, N)
    return matriz_equilibrio_nudo(nudo, extremos) * N .+ fuerza
end
#endregion
