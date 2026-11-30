# N4 · Convergencia con FIM.jl: B-17 (barra con carga lineal), B-26 (barra
# de sección variable) y B-27 (voladizo de canto variable), contrato-n4.md §4.
#
# Requiere ejemplos/benchmarks_basicos.jl (contraste, booleana, VI, CI y
# comprobaciones_comunes).
#
# Clasificación: los valores de convergencia (desplazamientos nodales
# exactos de B-17, errores frente a la analítica y pendientes) son
# verificación independiente; la desigualdad u_h ≤ u (δ_h ≤ δ) es un signo
# esperado del método de rigidez (el MEF es más rígido) con integración
# exacta. Las tolerancias de pendiente (± 0,1) y el suelo de redondeo
# (error ≥ 10³·rtol_resolucion(κ)·|valor|) son los del contrato (§5).

using FIM
using LinearAlgebra: dot, eigvals, Symmetric, diag

# Datos sintéticos (SIN) de la comprobación previa del contrato §4.
const DATOS_B17 = (L = 2.0, E = 210e9, A = 4e-3, q0 = 5.0e3)
const DATOS_B26 = (L = 2.0, E = 210e9, A0 = 4e-3, c = 0.5, P = 1000.0)
const DATOS_B27 = (L = 2.0, E = 210e9, A0 = 4e-3, I0 = 2e-5, c = 0.5, P = 1000.0)

const HIPOTESIS_N4 = ["pequeños desplazamientos", "material elástico lineal", "Euler–Bernoulli (vigas)",
                      "sección variable continua según la ley indicada", "datos sintéticos (SIN)"]

# Elemento horizontal de x0 a x0 + h: locales = globales (T = I).
_horizontal(x0, h) = ([x0, x0 + h], [0.0, 0.0])

"""
    resolver_barra_axial(; L, E, n_el, A, carga, P = 0.0, n_gauss = 2, variante = :integrada, fE = 1.0)

Barra en el eje X₂D, empotrada en x = 0, con n_el elementos lineales
iguales. `A` es un número o una función A(x) (x global); `carga` es nothing
o una función q(x) axil [N/m] (x global) y `P` una fuerza en x = L.
Variantes de rigidez: `:integrada` (rigidez_local_barra2d_integrada con
`n_gauss`), `:prismatica` (A en el centro del elemento, expresión cerrada
de N2) y `:extremo` (A en el nudo inicial). Los gdl transversales, sin
rigidez, se prescriben.
"""
function resolver_barra_axial(; L, E, n_el, A, carga = nothing, P = 0.0, n_gauss = 2, variante = :integrada, fE = 1.0)
    variante in (:integrada, :prismatica, :extremo) || throw(ArgumentError("variante desconocida: $variante"))
    Af = A isa Real ? (x -> Float64(A)) : A
    h = L / n_el
    nn = n_el + 1
    coord = [collect(range(0.0, L; length = nn)) zeros(nn)]
    gdl = numerar_gdl(nn, 2)
    K = zeros(2nn, 2nn); f = zeros(2nn)
    for e in 1:n_el
        x0 = coord[e, 1]
        ex, ey = _horizontal(x0, h)
        Ee = fE * E                                       # fE ≠ 1 solo en los metatests
        Kl = if variante === :integrada
            rigidez_local_barra2d_integrada(Ee, x -> Af(x0 + x), h; n_gauss)
        elseif variante === :prismatica
            rigidez_local_barra2d(Ee, Af(x0 + h / 2), h)
        else
            rigidez_local_barra2d(Ee, Af(x0), h)
        end
        fe = carga === nothing ? zeros(4) :
             cargas_nodales_equivalentes_barra2d(ex, ey; qx = x -> carga(x0 + x), n_gauss)
        ensamblar!(K, f, gdl_elemento(gdl, (e, e + 1)), Kl, fe)
    end
    f[gdl[nn, 1]] += P
    prescritos = vcat(gdl[1, 1], gdl[:, 2])
    u, r = resolver(K, f, prescritos)
    return (; x = coord[:, 1], K, f, u, r, gdl, prescritos, u_nudos = u[gdl[:, 1]],
            U_h = dot(f, u) / 2, diagnostico = diagnosticar_rigidez(K, prescritos))
end

"""
    resolver_voladizo_variable(; L, E, A, I, P, n_el, variante = :gauss3, fE = 1.0)

Voladizo en el eje X₂D, empotrado en x = 0, con carga P según −Y en x = L y
n_el elementos viga-pórtico iguales. `A`, `I`: números o funciones de x
global. `fE` multiplica E de todos los elementos (solo en los metatests:
una perturbación en un solo elemento, de tamaño h, también se anularía al
refinar; la global no). Variantes: `:gauss3`, `:gauss2`, `:gauss1` (rigidez integrada con
3, 2 o 1 puntos) y `:prismatica` (A e I en el centro del elemento,
expresión cerrada de N2). Devuelve δ_h = −u_Y(L).
"""
function resolver_voladizo_variable(; L, E, A, I, P, n_el, variante = :gauss3, fE = 1.0)
    variante in (:gauss3, :gauss2, :gauss1, :prismatica) || throw(ArgumentError("variante desconocida: $variante"))
    Af = A isa Real ? (x -> Float64(A)) : A
    If = I isa Real ? (x -> Float64(I)) : I
    h = L / n_el
    nn = n_el + 1
    coord = [collect(range(0.0, L; length = nn)) zeros(nn)]
    gdl = numerar_gdl(nn, 3)
    K = zeros(3nn, 3nn)
    for e in 1:n_el
        x0 = coord[e, 1]
        Ee = fE * E                                       # fE ≠ 1 solo en los metatests
        Kl = if variante === :prismatica
            rigidez_local_viga2d(Ee, Af(x0 + h / 2), If(x0 + h / 2), h)
        else
            ng = variante === :gauss3 ? 3 : variante === :gauss2 ? 2 : 1
            rigidez_local_viga2d_integrada(Ee, x -> Af(x0 + x), x -> If(x0 + x), h; n_gauss = ng)
        end
        ensamblar!(K, gdl_elemento(gdl, (e, e + 1)), Kl)
    end
    f = zeros(3nn); f[gdl[nn, 2]] = -P
    u, r = resolver(K, f, gdl[1, :])
    return (; x = coord[:, 1], K, f, u, r, gdl, prescritos = gdl[1, :], delta_h = -u[gdl[nn, 2]],
            U_h = dot(f, u) / 2, diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end

"""
    serie_convergencia(resolver, mallas; valor, referencia)

Resuelve con cada n_el de `mallas` y devuelve h, el valor de control
(`valor(sol)`), su error frente a `referencia`, U_h y κ por malla.
"""
function serie_convergencia(resolver, mallas; valor, referencia)
    sols = [resolver(n) for n in mallas]
    h = [s.x[2] - s.x[1] for s in sols]
    v = [valor(s) for s in sols]
    return (n_el = collect(mallas), h = h, valor = v, error = referencia .- v,
            U_h = [s.U_h for s in sols], kappa = [s.diagnostico.condicion for s in sols])
end

"""
    contraste_pendiente(nombre, serie; esperada, tolerancia = 0.1, referencia)

Pendiente del ajuste log–log de |error| frente a h (`pendiente_convergencia`)
dentro de esperada ± tolerancia (contrato §5), y suelo de redondeo: el
menor error debe ser ≥ 10³·rtol_resolucion(κ)·|referencia|.
"""
function contraste_pendiente(nombre, serie; esperada, tolerancia = 0.1, referencia)
    p, res = pendiente_convergencia(serie.h, abs.(serie.error))
    suelo = 1e3 * rtol_resolucion(maximum(serie.kappa)) * abs(referencia)
    return [merge(contraste("pendiente de convergencia: " * nombre, VI, p, esperada; atol = tolerancia, rtol = 0.0),
                  (residuo_ajuste = res,)),
            booleana("error de la malla más fina por encima del suelo de redondeo: " * nombre, "residuo",
                     minimum(abs.(serie.error)) >= suelo)]
end

"""
    amplificacion_errores(series, ref)

Amplificación de la reproducibilidad por la cancelación de los errores
(contrato §5): máx |referencia|/máx|error| sobre las series, es decir, la de
la malla MÁS GRUESA. Cubre las listas de errores (cada una se compara como
un bloque cuya escala es su error mayor) y las de valores (δ_h, U_h, u
nodales), que no tienen cancelación. NO cubre la pendiente ni el residuo del
ajuste, que salen de los errores finos (amplificación ref/mín|error|, hasta
≈ 10⁶ en B-27): se declaran en `no_comparar_valor` en el JSON,
`comprobar_referencias` no los compara en valor y un test los recalcula
desde los errores guardados (H1 de la revisión de N4).
"""
amplificacion_errores(series, ref) = maximum(abs(r) / maximum(abs.(s.error)) for (s, r) in zip(series, ref))

# ---------------------------------------------------------------------------
# Mallas (contrato §5: rama asintótica, ≥ 3 refinamientos, error de la malla
# más fina ≥ 10³·rtol_resolucion(κ)·|valor|)
# ---------------------------------------------------------------------------

const MALLAS_B17 = [2, 4, 8, 16, 32, 64]
const MALLAS_B26 = [2, 4, 8, 16, 32, 64]
# Rama asintótica de B-17 y B-26 (n ≥ 8; H3 de la revisión): las mallas 2 y 4
# son preasintóticas (pendientes locales 1,94 en B-17 y 0,905 con A en el
# extremo en B-26).
const ASINTOTICA_B17 = [8, 16, 32, 64]
const ASINTOTICA_B26 = [8, 16, 32, 64]
# B-27: la serie que se muestra y la rama asintótica del ajuste (n ≥ 8). Con
# n = 32 el error relativo (≈ 8·10⁻⁸) ya queda por debajo del suelo de
# redondeo con κ ≈ 1,7·10⁶, así que la serie termina en 16.
const MALLAS_B27 = [1, 2, 4, 8, 10, 12, 14, 16]
const ASINTOTICA_B27 = [8, 10, 12, 14, 16]

_sub(s, ns) = (idx = findall(in(ns), s.n_el);
               (n_el = s.n_el[idx], h = s.h[idx], valor = s.valor[idx], error = s.error[idx],
                U_h = s.U_h[idx], kappa = s.kappa[idx]))

# ---------------------------------------------------------------------------
# B-17 · barra con carga axial lineal
# ---------------------------------------------------------------------------

function resolver_b17(n; L, E, A, q0, n_gauss = 2, fE = 1.0, kw...)
    return resolver_barra_axial(; L, E, A, n_el = n, carga = x -> q0 * x / L, n_gauss, fE)
end

function comprobar_b17(; L, E, A, q0, n_gauss = 2, fE = 1.0, kw...)
    ref = AnaliticaIntegracion.b17(; L, E, A, q0, x = [0.0])
    sols = [resolver_b17(n; L, E, A, q0, n_gauss, fE) for n in MALLAS_B17]
    c = NamedTuple[]
    for s in sols
        t = tolerancias_benchmark(s.diagnostico.condicion; desplazamiento = q0 * L^2 / (E * A), energia = q0^2 * L^3 / (E * A))
        uex = AnaliticaIntegracion.b17(; L, E, A, q0, x = s.x).u
        n = length(s.x) - 1
        push!(c, contraste("desplazamientos nodales exactos (n_el = $n)", VI, s.u_nudos, uex;
                           atol = t.atol_desplazamiento, rtol = t.rtol))
        push!(c, contraste("U_h = ½uᵀKu = ½fᵀu (energia_deformacion; n_el = $n)", CI,
                           energia_deformacion(s.K, s.u), s.U_h; atol = t.atol_energia, rtol = t.rtol))
    end
    serie = (n_el = MALLAS_B17, h = [s.x[2] - s.x[1] for s in sols], valor = [s.U_h for s in sols],
             error = ref.U .- [s.U_h for s in sols], U_h = [s.U_h for s in sols],
             kappa = [s.diagnostico.condicion for s in sols])
    append!(c, contraste_pendiente("U − U_h ∝ h² (B-17; rama asintótica n ≥ 8)", _sub(serie, ASINTOTICA_B17);
                                   esperada = 2.0, referencia = ref.U))
    # Comprobaciones comunes de benchmarks.md en la malla más fina (H2):
    # rigidez, contorno, equilibrio global y Clapeyron; y la resultante del
    # vector de cargas integrado frente a ∫q = q₀L/2 y la reacción. La
    # resultante es consistencia interna: no depende de E (el metatest no la
    # toca) y es exacta incluso con 1 punto, porque Σ Nᵢ = 1.
    s = sols[end]
    t = tolerancias_benchmark(s.diagnostico.condicion; fuerza = q0 * L)
    cr = cota_residuo(s.K, s.u, s.f)
    push!(c, contraste("resultante de las cargas nodales equivalentes = ∫q dx = q₀L/2 (malla más fina)", CI,
                       sum(s.f[s.gdl[:, 1]]), q0 * L / 2; atol = 10length(s.f) * eps() * q0 * L, rtol = 0.0))
    push!(c, contraste("reacción en el empotramiento = −q₀L/2 (estática; malla más fina)", CI,
                       s.r[s.gdl[1, 1]], -q0 * L / 2; atol = sum(cr[s.gdl[:, 1]]) + t.atol_fuerza, rtol = 0.0))
    append!(c, comprobaciones_comunes(s.K, s.u, s.r, s.f, s.prescritos; gdl_X = s.gdl[:, 1], gdl_Y = s.gdl[:, 2],
                                      coord = [s.x zeros(length(s.x))]))
    push!(c, booleana("U_h < U en todas las mallas (el MEF es más rígido)", "signos", all(serie.error .> 0)))
    return c, serie, ref
end

# ---------------------------------------------------------------------------
# B-26 · barra de sección lineal
# ---------------------------------------------------------------------------

seccion_b26(; L, A0, c, kw...) = x -> A0 * (1 - c * x / L)

function series_b26(; L, E, A0, c, P, fE = 1.0, kw...)
    ref = AnaliticaIntegracion.b26(; L, E, A0, c, P)
    Af = seccion_b26(; L, A0, c)
    s(v) = serie_convergencia(n -> resolver_barra_axial(; L, E, A = Af, n_el = n, P, n_gauss = 1, variante = v, fE),
                              MALLAS_B26; valor = sol -> sol.u_nudos[end], referencia = ref.u_L)
    return (integrada = s(:integrada), prismatica = s(:prismatica), extremo = s(:extremo)), ref
end

function comprobar_b26(; L, E, A0, c, P, fE = 1.0, kw...)
    se, ref = series_b26(; L, E, A0, c, P, fE)
    t = merge(tolerancias_benchmark(maximum(se.integrada.kappa); desplazamiento = P * L / (E * A0)),
              (atol_fuerza_ref = rtol_resolucion(maximum(se.integrada.kappa)) * P,))
    ch = NamedTuple[]
    append!(ch, contraste_pendiente("u(L) con integración exacta (1 punto) ∝ h² (rama asintótica n ≥ 8)",
                                    _sub(se.integrada, ASINTOTICA_B26); esperada = 2.0, referencia = ref.u_L))
    append!(ch, contraste_pendiente("u(L) con A en el extremo del elemento ∝ h (rama asintótica n ≥ 8)",
                                    _sub(se.extremo, ASINTOTICA_B26); esperada = 1.0, referencia = ref.u_L))
    # Comprobaciones comunes en la malla más fina (H2): reacción = −P.
    s = resolver_barra_axial(; L, E, A = seccion_b26(; L, A0, c), n_el = MALLAS_B26[end], P, n_gauss = 1, fE)
    cr = cota_residuo(s.K, s.u, s.f)
    push!(ch, contraste("reacción en el empotramiento = −P (estática; malla más fina)", CI, s.r[s.gdl[1, 1]], -P;
                        atol = sum(cr[s.gdl[:, 1]]) + t.atol_fuerza_ref, rtol = 0.0))
    append!(ch, comprobaciones_comunes(s.K, s.u, s.r, s.f, s.prescritos; gdl_X = s.gdl[:, 1], gdl_Y = s.gdl[:, 2],
                                       coord = [s.x zeros(length(s.x))]))
    push!(ch, contraste("integración exacta = elementos prismáticos con A en el centro (n_gauss = 1)", CI,
                        se.integrada.valor, se.prismatica.valor; atol = t.atol_desplazamiento, rtol = t.rtol))
    push!(ch, booleana("u_h(L) ≤ u(L) con integración exacta (el MEF es más rígido)", "signos", all(se.integrada.error .>= 0)))
    return ch, se, ref
end

# ---------------------------------------------------------------------------
# B-27 · voladizo de canto variable
# ---------------------------------------------------------------------------

inercia_b27(; L, I0, c, kw...) = x -> I0 * (1 - c * x / L)^3
area_b27(; L, A0, c, kw...) = x -> A0 * (1 - c * x / L)

function series_b27(; L, E, A0, I0, c, P, fE = 1.0, kw...)
    ref = AnaliticaIntegracion.b27(; L, E, I0, c, P)
    If = inercia_b27(; L, I0, c); Af = area_b27(; L, A0, c)
    s(v) = serie_convergencia(n -> resolver_voladizo_variable(; L, E, A = Af, I = If, P, n_el = n, variante = v, fE),
                              MALLAS_B27; valor = sol -> sol.delta_h, referencia = ref.delta)
    return (gauss3 = s(:gauss3), gauss2 = s(:gauss2), prismatica = s(:prismatica)), ref
end

"""
Rango de la rigidez integrada con 1 punto de Gauss (modo espurio) y su
detección por `resolver` en un voladizo horizontal (gdl sin rigidez) y en
uno inclinado (vía de autovalores): B-27(c).
"""
function subintegracion_b27(; L, E, A0, I0, c, kw...)
    If = inercia_b27(; L, I0, c); Af = area_b27(; L, A0, c)
    K1 = rigidez_local_viga2d_integrada(E, Af, If, L; n_gauss = 1)
    K3 = rigidez_local_viga2d_integrada(E, Af, If, L; n_gauss = 3)
    # Rango con K escalada por su diagonal (como diagnosticar_rigidez): las
    # filas de diagonal nula son nulas (semidefinida positiva) y no suman
    # rango. En la escalada (diagonal unidad) el mayor autovalor es O(1); los
    # nulos quedan en el redondeo, ≲ n·eps ≈ 10⁻¹⁵, y los no nulos por encima
    # de 1/κ̃ (κ̃ ≲ 10⁴ en un elemento con estos datos). El umbral 10⁻¹⁰ está
    # entre ambos con márgenes de 10⁵ y 10⁶ (H8; N4 de la segunda comprobación).
    function rango(K)
        dg = diag(K); idx = findall(>(0), dg)
        Ks = K[idx, idx] ./ sqrt.(dg[idx] * dg[idx]')
        return count(>(1e-10), abs.(eigvals(Symmetric(Ks))))
    end
    function detecta(angulo)
        n = 4; h = L / n
        coord = [collect(range(0.0, L; length = n + 1)) .* cos(angulo) collect(range(0.0, L; length = n + 1)) .* sin(angulo)]
        gdl = numerar_gdl(n + 1, 3)
        K = zeros(3(n + 1), 3(n + 1))
        for e in 1:n
            ex, ey = coordenadas_elemento(coord, (e, e + 1))
            T = transformacion_viga2d(ex, ey)
            x0 = (e - 1) * h
            Kl = rigidez_local_viga2d_integrada(E, x -> Af(x0 + x), x -> If(x0 + x), h; n_gauss = 1)
            ensamblar!(K, gdl_elemento(gdl, (e, e + 1)), transpose(T) * Kl * T)
        end
        f = zeros(3(n + 1)); f[gdl[n+1, 2]] = -1.0
        try
            resolver(K, f, gdl[1, :]; gdl, coord)
            return false
        catch err
            return err isa MecanismoError
        end
    end
    return (rango_1_punto = rango(K1), rango_3_puntos = rango(K3),
            detecta_horizontal = detecta(0.0), detecta_inclinado = detecta(deg2rad(30)))
end

function comprobar_b27(; L, E, A0, I0, c, P, fE = 1.0, kw...)
    se, ref = series_b27(; L, E, A0, I0, c, P, fE)
    ch = NamedTuple[]
    append!(ch, contraste_pendiente("δ con Hermite y 3 puntos de Gauss ∝ h⁴ (rama asintótica)", _sub(se.gauss3, ASINTOTICA_B27);
                                    esperada = 4.0, referencia = ref.delta))
    append!(ch, contraste_pendiente("δ con 2 puntos de Gauss ∝ h⁴ (cambia la constante)", _sub(se.gauss2, ASINTOTICA_B27);
                                    esperada = 4.0, referencia = ref.delta))
    append!(ch, contraste_pendiente("δ con elementos prismáticos de I central ∝ h²", _sub(se.prismatica, ASINTOTICA_B27);
                                    esperada = 2.0, referencia = ref.delta))
    push!(ch, booleana("δ_h ≤ δ con integración exacta (3 puntos)", "signos", all(se.gauss3.error .>= 0)))
    # Comprobaciones comunes en la malla más fina con 3 puntos (H2):
    # reacciones R_Y = P y momento de empotramiento antihorario PL (el
    # esfuerzo M(0) = −PL según ADR-010, que tracciona la fibra superior).
    s = resolver_voladizo_variable(; L, E, A = area_b27(; L, A0, c), I = inercia_b27(; L, I0, c), P,
                                   n_el = MALLAS_B27[end], variante = :gauss3, fE)
    cr = cota_residuo(s.K, s.u, s.f)
    g = s.gdl
    push!(ch, contraste("reacciones del empotramiento (R_X, R_Y, M) = (0, P, PL) (estática; malla más fina)", CI,
                        s.r[g[1, :]], [0.0, P, P * L];
                        atol = [sum(cr[g[:, 1]]), sum(cr[g[:, 2]]), sum(abs.(s.x) .* cr[g[:, 2]] .+ cr[g[:, 3]])] .+
                               rtol_resolucion(s.diagnostico.condicion) .* [P, P, P * L], rtol = 0.0))
    append!(ch, comprobaciones_comunes(s.K, s.u, s.r, s.f, s.prescritos; gdl_X = g[:, 1], gdl_Y = g[:, 2],
                                       coord = [s.x zeros(length(s.x))], gdl_phi = g[:, 3]))
    sub = subintegracion_b27(; L, E, A0, I0, c)
    push!(ch, booleana("1 punto de Gauss: K̄ de rango 2 (axil 1 + flexión 1) frente a 3; modo espurio", "rigidez",
                       sub.rango_1_punto == 2 && sub.rango_3_puntos == 3))
    push!(ch, booleana("resolver detecta el modo espurio (voladizo horizontal e inclinado)", "rigidez",
                       sub.detecta_horizontal && sub.detecta_inclinado))
    return ch, se, ref, sub
end
