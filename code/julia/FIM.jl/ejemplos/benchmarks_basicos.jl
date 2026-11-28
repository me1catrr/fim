# Benchmarks básicos B-03, B-04, B-06 y B-08 resueltos con FIM.jl (método
# directo de rigidez), y su contraste con la referencia analítica, que se
# recibe como dato.
#
# Lo usan test/test_benchmarks_basicos.jl y los generadores
# code/julia/referencia/generar_b0{3,4,6,8}.jl. Las regiones
# `#region … #endregion` pueden mostrarse en el libro (shortcode `codigo`).
#
# Sistema computacional 2D (ADR-012), unidades SI. Datos sintéticos de
# prueba (clase SIN, ADR-007): no son datos del colector.
#
# Clasificación de las comprobaciones (como en B-13, H1/H14; revisión de N2a,
# R1–R2):
# - verificacion_independiente: usan información que el motor no usa. En
#   estas estructuras isostáticas son solo los DESPLAZAMIENTOS (dependen de
#   las rigideces). Un metatest perturba E o k solo en el motor y exige que
#   todas fallen;
# - verificacion_redundante: la energía frente a la analítica, que con una
#   sola carga equivale al contraste del desplazamiento cargado;
# - consistencia_interna: esfuerzos y reacciones frente a la estática (en una
#   estructura isostática los da el equilibrio, que el motor cumple por
#   construcción con r = K u − f), equilibrio global y Clapeyron. Deben
#   seguir cumpliéndose aunque se perturbe la rigidez;
# - contorno, signos y rigidez.

using FIM
using LinearAlgebra: dot

const VI, VR, CI = "verificacion_independiente", "verificacion_redundante", "consistencia_interna"

# Contraste |valor − referencia| ≤ atol + rtol·|referencia|, con su registro.
function contraste(nombre, categoria, valor, referencia; atol, rtol)
    return (; nombre, categoria, valor, referencia,
            tolerancia = maximum(atol .+ rtol .* abs.(referencia)),
            cumple = concuerda(valor, referencia; atol, rtol))
end
booleana(nombre, categoria, cumple) =
    (; nombre, categoria, valor = NaN, referencia = NaN, tolerancia = 0.0, cumple)

"""
    tolerancias_benchmark(condicion; escalas...) -> NamedTuple

`rtol = rtol_resolucion(κ)` y, por cada magnitud característica de
`escalas` (por ejemplo `desplazamiento = PL/EA`, `fuerza = P`),
`atol_<magnitud> = rtol × escala`, en las unidades de esa magnitud.
"""
function tolerancias_benchmark(condicion; escalas...)
    rtol = rtol_resolucion(condicion)
    nombres = Tuple(Symbol("atol_", k) for k in keys(escalas))
    atol = NamedTuple{nombres}(Tuple(rtol * v for v in values(values(escalas))))
    return merge((condicion = condicion, rtol = rtol), atol)
end

"""
    comprobaciones_comunes(K, u, r, f, prescritos; gdl_X, gdl_Y, coord, gdl_phi)

Rigidez (K simétrica bit a bit y K reducida de rango completo), contorno
esencial (prescritos exactamente nulos) y consistencia interna: equilibrio
global de fuerzas (y de momentos alrededor del origen si se dan `coord`)
con la cota de una resolución estable (`cota_residuo`) y Clapeyron
(½uᵀKu = ½fᵀu, con u prescritos nulos).
"""
function comprobaciones_comunes(K, u, r, f, prescritos; gdl_X, gdl_Y = Int[],
                                coord = nothing, gdl_phi = Int[])
    d = diagnosticar_rigidez(K, prescritos)
    cota = cota_residuo(K, u, f)
    t = r .+ f
    c = [booleana("K simétrica bit a bit", "rigidez", K == transpose(K)),
         booleana("K reducida de rango completo", "rigidez",
                  d.rango == length(d.libres) && isfinite(d.condicion)),
         booleana("desplazamientos prescritos exactamente nulos", "contorno",
                  all(==(0.0), u[prescritos])),
         contraste("suma de fuerzas X (= Σ(Ku)_X)", CI, sum(t[gdl_X]), 0.0; atol = sum(cota[gdl_X]), rtol = 0.0)]
    isempty(gdl_Y) || push!(c, contraste("suma de fuerzas Y (= Σ(Ku)_Y)", CI, sum(t[gdl_Y]), 0.0;
                                         atol = sum(cota[gdl_Y]), rtol = 0.0))
    if coord !== nothing
        X, Y = coord[:, 1], coord[:, 2]
        m = sum(X .* t[gdl_Y] .- Y .* t[gdl_X]) + (isempty(gdl_phi) ? 0.0 : sum(t[gdl_phi]))
        cm = sum(abs.(X) .* cota[gdl_Y] .+ abs.(Y) .* cota[gdl_X]) + (isempty(gdl_phi) ? 0.0 : sum(cota[gdl_phi]))
        push!(c, contraste("suma de momentos en el origen", CI, m, 0.0; atol = cm, rtol = 0.0))
    end
    W = dot(u, K * u) / 2
    push!(c, contraste("Clapeyron: ½uᵀKu = ½fᵀu", CI, W, dot(f, u) / 2;
                       atol = 10 * length(u) * eps() * (abs.(u)' * abs.(K) * abs.(u) / 2), rtol = 0.0))
    return c
end

# ---------------------------------------------------------------------------
# B-03 · Muelles en serie
# ---------------------------------------------------------------------------

const DATOS_B03 = (k1 = 3.0e5, k2 = 1.5e5, F = 1.2e3)   # N/m, N/m, N
const HIPOTESIS_B03 = ["muelles lineales sin masa", "gdl colineales según X", "pequeños desplazamientos"]

function resolver_b03(; k1, k2, F)
    #region b03
    K = zeros(3, 3)                          # gdl: u₁, u₂, u₃ (según X)
    ensamblar!(K, [1, 2], rigidez_muelle(k1))
    ensamblar!(K, [2, 3], rigidez_muelle(k2))
    f = [0.0, 0.0, F]
    u, r = resolver(K, f, [1])               # nudo 1 fijo
    N1 = fuerza_muelle(k1, u[[1, 2]])
    N2 = fuerza_muelle(k2, u[[2, 3]])
    #endregion
    return (; K, f, u, r, N1, N2, prescritos = [1], diagnostico = diagnosticar_rigidez(K, [1]))
end

tolerancias_b03(sol; k1, k2, F) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(F) / min(k1, k2),
                          fuerza = abs(F), energia = F^2 / min(k1, k2))

function comprobar_b03(sol, ref; k1, k2, F)
    t = tolerancias_b03(sol; k1, k2, F)
    rtol = t.rtol
    c = [contraste("u2 frente a F/k1", VI, sol.u[2], ref.u2; atol = t.atol_desplazamiento, rtol),
         contraste("u3 frente a F(1/k1 + 1/k2)", VI, sol.u[3], ref.u3; atol = t.atol_desplazamiento, rtol),
         contraste("energía ½uᵀKu frente a F²(1/k1 + 1/k2)/2 (= contraste de u3)", VR,
                   dot(sol.u, sol.K * sol.u) / 2, ref.U; atol = t.atol_energia, rtol),
         contraste("esfuerzo del muelle 1 = F (estática)", CI, sol.N1, ref.N1; atol = t.atol_fuerza, rtol),
         contraste("esfuerzo del muelle 2 = F (estática)", CI, sol.N2, ref.N2; atol = t.atol_fuerza, rtol),
         contraste("reacción en 1 = −F (estática)", CI, sol.r[1], ref.R1; atol = t.atol_fuerza, rtol),
         booleana("muelles traccionados (N > 0) con F > 0", "signos", sol.N1 > 0 && sol.N2 > 0)]
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos; gdl_X = 1:3))
    return c
end

# ---------------------------------------------------------------------------
# B-04 · Barra empotrada–libre con carga axial
# ---------------------------------------------------------------------------

const DATOS_B04 = (L = 2.0, E = 210e9, A = 3e-4, P = 1.0e4)   # m, Pa, m², N
const HIPOTESIS_B04 = ["pequeños desplazamientos", "material elástico lineal", "barra articulada, solo axil",
                       "sección constante", "carga axial de tracción (sin inestabilidad)"]

function resolver_b04(; L, E, A, P)
    #region b04
    coord = [0.0 0.0; L 0.0]                 # nudo 1 empotrado, nudo 2 libre
    gdl = numerar_gdl(2, 2)                  # (u_X, u_Y) por nudo
    ex, ey = coordenadas_elemento(coord, (1, 2))
    g = gdl_elemento(gdl, (1, 2))
    K = zeros(4, 4)
    ensamblar!(K, g, rigidez_barra2d(ex, ey; E = E, A = A))
    f = zeros(4)
    f[gdl[2, 1]] = P                         # P según el eje (la alarga)
    # El nudo 2 solo tiene rigidez según el eje de la barra: sin impedir su
    # movimiento vertical, u_Y sería un gdl sin rigidez (resolver lo detecta).
    prescritos = [gdl[1, 1], gdl[1, 2], gdl[2, 2]]
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    N = esfuerzos_barra2d(ex, ey, u[g]; E = E, A = A)
    #endregion
    return (; coord, gdl, K, f, u, r, N, prescritos,
            diagnostico = diagnosticar_rigidez(K, prescritos))
end

tolerancias_b04(sol; L, E, A, P) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(P) * L / (E * A),
                          fuerza = abs(P), energia = P^2 * L / (E * A))

function comprobar_b04(sol, ref; L, E, A, P)
    t = tolerancias_b04(sol; L, E, A, P)
    rtol = t.rtol
    g = sol.gdl
    c = [contraste("alargamiento del extremo frente a PL/(EA)", VI, sol.u[g[2, 1]], ref.delta;
                   atol = t.atol_desplazamiento, rtol),
         contraste("energía ½fᵀu frente a Pδ/2 (= contraste del alargamiento)", VR, dot(sol.f, sol.u) / 2, ref.U;
                   atol = t.atol_energia, rtol),
         contraste("N frente a P (estática)", CI, sol.N, ref.N; atol = t.atol_fuerza, rtol),
         contraste("reacción X en el empotramiento (estática)", CI, sol.r[g[1, 1]], ref.R.X; atol = t.atol_fuerza, rtol),
         booleana("barra traccionada (N > 0) con P > 0", "signos", sol.N > 0)]
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord))
    return c
end

# ---------------------------------------------------------------------------
# B-06 · Celosía simétrica de dos barras
# ---------------------------------------------------------------------------

# Barras tubulares de unos 40 × 2,5 mm (A ≈ 3·10⁻⁴ m², I ≈ 5,2·10⁻⁸ m⁴):
# I solo se usa para comprobar que la hipótesis «sin pandeo» es razonable.
const DATOS_B06 = (L = 2.0, E = 210e9, A = 3e-4, I_seccion = 5.2e-8, P = 1.0e3, theta = π / 6)
const HIPOTESIS_B06 = ["pequeños desplazamientos", "material elástico lineal",
                       "barras articuladas en los dos extremos, solo axil", "sección constante",
                       "sin pandeo de las barras comprimidas: |N|/P_cr ≈ 3,7 % con la sección tubular declarada"]

function resolver_b06(; L, E, A, P, theta, I_seccion = nothing)
    #region b06
    a, h = L * cos(theta), L * sin(theta)
    coord = [-a 0.0; a 0.0; 0.0 h]           # apoyos 1 y 2; vértice 3
    gdl = numerar_gdl(3, 2)
    K = zeros(6, 6)
    barras = ((1, 3), (2, 3))
    for b in barras
        ex, ey = coordenadas_elemento(coord, b)
        ensamblar!(K, gdl_elemento(gdl, b), rigidez_barra2d(ex, ey; E = E, A = A))
    end
    f = zeros(6)
    f[gdl[3, 2]] = -P                        # P hacia abajo en el vértice
    prescritos = vec(gdl[1:2, :]')           # apoyos articulados fijos
    u, r = resolver(K, f, prescritos; gdl = gdl, coord = coord)
    N = [esfuerzos_barra2d(coordenadas_elemento(coord, b)..., u[gdl_elemento(gdl, b)]; E = E, A = A)
         for b in barras]
    #endregion
    return (; coord, gdl, K, f, u, r, N, prescritos, diagnostico = diagnosticar_rigidez(K, prescritos))
end

tolerancias_b06(sol; L, E, A, P, theta, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(P) * L / (E * A * sin(theta)^2),
                          fuerza = abs(P), energia = P^2 * L / (E * A * sin(theta)^2))

function comprobar_b06(sol, ref; L, E, A, P, theta, kw...)
    t = tolerancias_b06(sol; L, E, A, P, theta)
    rtol = t.rtol
    g = sol.gdl
    c = [contraste("descenso del vértice frente a PL/(2EA sen²θ)", VI, sol.u[g[3, 2]], ref.v_vertice;
                   atol = t.atol_desplazamiento, rtol),
         contraste("energía ½fᵀu frente a Pδ/2 (= contraste del descenso)", VR, dot(sol.f, sol.u) / 2, ref.U;
                   atol = t.atol_energia, rtol),
         contraste("N de las dos barras frente a −P/(2 sen θ) (estática)", CI, sol.N, fill(ref.N, 2);
                   atol = t.atol_fuerza, rtol),
         contraste("desplazamiento horizontal del vértice nulo (simetría del modelo)", CI, sol.u[g[3, 1]], 0.0;
                   atol = t.atol_desplazamiento, rtol = 0.0),
         contraste("reacciones del apoyo izquierdo (estática)", CI, sol.r[g[1, :]], [ref.R_izq.X, ref.R_izq.Y];
                   atol = t.atol_fuerza, rtol),
         contraste("reacciones del apoyo derecho (estática)", CI, sol.r[g[2, :]], [ref.R_der.X, ref.R_der.Y];
                   atol = t.atol_fuerza, rtol),
         booleana("barras comprimidas (N < 0) con la carga hacia abajo", "signos", all(<(0), sol.N))]
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord))
    return c
end

# ---------------------------------------------------------------------------
# B-08 · Voladizo con carga puntual en el extremo (n elementos)
# ---------------------------------------------------------------------------

const DATOS_B08 = (L = 2.0, E = 210e9, A = 2e-3, I = 4e-6, P = 5.0e3, n = 4)
const HIPOTESIS_B08 = ["pequeños desplazamientos", "material elástico lineal",
                       "Euler–Bernoulli (sin deformación por cortante)", "sección constante",
                       "sin carga axial (axil y flexión desacoplados)"]

function resolver_b08(; L, E, A, I, P, n)
    #region b08
    x = collect(range(0.0, L; length = n + 1))
    coord = [x zeros(n + 1)]                 # empotramiento en el nudo 1
    gdl = numerar_gdl(n + 1, 3)              # (u_X, u_Y, φ) por nudo
    K = zeros(3(n + 1), 3(n + 1))
    for e in 1:n
        ex, ey = coordenadas_elemento(coord, (e, e + 1))
        ensamblar!(K, gdl_elemento(gdl, (e, e + 1)), rigidez_viga2d(ex, ey; E = E, A = A, I = I))
    end
    f = zeros(3(n + 1))
    f[gdl[n+1, 2]] = -P                      # P hacia abajo en el extremo
    u, r = resolver(K, f, gdl[1, :]; gdl = gdl, coord = coord)
    esf = [esfuerzos_viga2d(coordenadas_elemento(coord, (e, e + 1))...,
                            u[gdl_elemento(gdl, (e, e + 1))]; E = E, A = A, I = I) for e in 1:n]
    #endregion
    return (; x, coord, gdl, K, f, u, r, esf, prescritos = gdl[1, :],
            diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end

"""
    amplificacion_hermite(sol; E, I) -> Float64

Factor de amplificación del redondeo al recuperar M y V con las derivadas de
Hermite: max(Σ|términos| / |resultado|) sobre los extremos i de cada
elemento. M y V son combinaciones de desplazamientos nodales con
cancelación, así que su error relativo puede ser ese factor mayor que el de
los desplazamientos (R3 de la revisión de N2a).
"""
function amplificacion_hermite(sol; E, I)
    a = 1.0
    for (e, s) in enumerate(sol.esf)
        ue = sol.u[gdl_elemento(sol.gdl, (e, e + 1))]
        L = sol.x[e+1] - sol.x[e]
        v1, φ1, v2, φ2 = ue[2], ue[3], ue[5], ue[6]     # elementos horizontales: locales = globales
        tM = E * I / L^2 .* abs.([-6v1, -4L * φ1, 6v2, -2L * φ2])
        tV = E * I / L^3 .* abs.([12v1, 6L * φ1, -12v2, 6L * φ2])
        abs(s.M[1]) > 0 && (a = max(a, sum(tM) / abs(s.M[1])))
        abs(s.V[1]) > 0 && (a = max(a, sum(tV) / abs(s.V[1])))
    end
    return a
end

tolerancias_b08(sol; L, E, I, P, kw...) =
    tolerancias_benchmark(sol.diagnostico.condicion; desplazamiento = abs(P) * L^3 / (3 * E * I),
                          giro = abs(P) * L^2 / (3 * E * I), fuerza = abs(P), momento = abs(P) * L,
                          energia = P^2 * L^3 / (3 * E * I))

function comprobar_b08(sol, ref; L, E, I, P, kw...)
    t = tolerancias_b08(sol; L, E, I, P)
    rtol = t.rtol
    # M y V se recuperan con cancelación: sus tolerancias se multiplican por
    # el factor de amplificación de Hermite.
    am = amplificacion_hermite(sol; E, I)
    g = sol.gdl
    n = length(sol.esf)
    M_i = [s.M[1] for s in sol.esf]          # M en el nudo i de cada elemento
    V = [s.V[1] for s in sol.esf]
    medio = findfirst(x -> isapprox(x, L / 2; rtol = 1e-12), sol.x)
    c = [contraste("flechas nodales frente a −Px²(3L − x)/(6EI)", VI, sol.u[g[:, 2]], ref.v;
                   atol = t.atol_desplazamiento, rtol),
         contraste("giros nodales frente a −Px(2L − x)/(2EI)", VI, sol.u[g[:, 3]], ref.phi;
                   atol = t.atol_giro, rtol),
         contraste("energía ½fᵀu frente a P²L³/(6EI) (= contraste de la flecha del extremo)", VR,
                   dot(sol.f, sol.u) / 2, ref.U; atol = t.atol_energia, rtol),
         contraste("V = −P en todos los elementos (estática)", CI, V, fill(ref.V, n);
                   atol = am * t.atol_fuerza, rtol = am * rtol),
         contraste("M en los nudos frente a −P(L − x) (estática)", CI, M_i, ref.M[1:n];
                   atol = am * t.atol_momento, rtol = am * rtol),
         contraste("reacción vertical P (estática)", CI, sol.r[g[1, 2]], ref.R.Y; atol = t.atol_fuerza, rtol),
         contraste("momento de reacción PL antihorario (estática)", CI, sol.r[g[1, 3]], ref.R.M;
                   atol = t.atol_momento, rtol),
         contraste("u_X = 0 en todos los nudos (sin carga axial)", CI, sol.u[g[:, 1]], zeros(n + 1);
                   atol = t.atol_desplazamiento, rtol = 0.0),
         contraste("M = 0 en el extremo libre", "contorno", sol.esf[end].M[end], 0.0;
                   atol = am * t.atol_momento, rtol = 0.0),
         booleana("M < 0 en el empotramiento (tracciona la fibra superior)", "signos", M_i[1] < 0),
         booleana("el extremo baja y gira en sentido horario", "signos",
                  sol.u[g[end, 2]] < 0 && sol.u[g[end, 3]] < 0)]
    if medio !== nothing && medio <= n
        push!(c, contraste("M(L/2) = −PL/2 (estática)", CI, sol.esf[medio].M[1], -P * L / 2;
                           atol = am * t.atol_momento, rtol = am * rtol))
    end
    append!(c, comprobaciones_comunes(sol.K, sol.u, sol.r, sol.f, sol.prescritos;
                                      gdl_X = g[:, 1], gdl_Y = g[:, 2], coord = sol.coord, gdl_phi = g[:, 3]))
    return c
end

# ---------------------------------------------------------------------------
# Escritura de la referencia JSON de un benchmark (la usan los generadores)
# ---------------------------------------------------------------------------

"""
    escribir_benchmark(id, titulo; hipotesis, modelo, datos, unidades, analitica,
                       matricial, comprobaciones, tolerancias, condicion,
                       generador, raiz, fecha)

Comprueba que todas las `comprobaciones` se cumplen (si no, lanza un error y
no escribe nada) y escribe `data/referencia/<id>.json` con
`escribir_referencia`. Los datos son sintéticos (clase SIN, ADR-007); los
resultados, numéricos (NUM). `tolerancias` son las de verificación
(`tolerancias_bXX`); `condicion` es el κ declarado para la reproducibilidad
(rtol = 100·κ·eps en la CI), que incluye la amplificación de las magnitudes
recuperadas con cancelación.
"""
function escribir_benchmark(id, titulo; hipotesis, modelo, datos, unidades, analitica, matricial,
                            comprobaciones, tolerancias, condicion, generador, raiz, fecha,
                            entradas = ["benchmarks_basicos.jl"], extra = NamedTuple())
    fallos = [c.nombre for c in comprobaciones if !c.cumple]
    isempty(fallos) || error("$id: comprobaciones no superadas: $(join(fallos, "; "))")
    # Analíticas y ejemplos de los que dependen los datos (sus huellas van a
    # los metadatos). Los ejemplos básicos siempre: contienen los contrastes.
    nombres_entradas = unique(vcat(entradas, "benchmarks_basicos.jl"))
    ficheros = vcat([joinpath(pkgdir(FIM), "analiticas", f) for f in entradas],
                    [joinpath(pkgdir(FIM), "ejemplos", f) for f in nombres_entradas])
    categorias = unique(c.categoria for c in comprobaciones)
    documento = (
        benchmark = uppercase(id[1:1]) * "-" * id[2:end],
        titulo = titulo,
        catalogo = "planificacion/benchmarks.md",
        aviso = "Datos sintéticos de prueba (clase SIN, ADR-007); no son datos del colector.",
        clases_de_dato = (datos = "SIN", analitica = "NUM", matricial = "NUM"),
        hipotesis = hipotesis,
        modelo = modelo,
        datos = datos,
        unidades = unidades,
        analitica = analitica,
        matricial = matricial,
        tolerancias = merge((criterio = "|a − b| ≤ atol + rtol·|b| (b: referencia analítica)",),
                            tolerancias,
                            (justificacion = "rtol = 10·κ·eps + 50·eps (rtol_resolucion), con κ el número de condición de la rigidez reducida escalada; atol = rtol × magnitud característica",)),
        reproducibilidad = (condicion_declarada = condicion,
                            nota = "metadatos.condicion fija solo la tolerancia de reproducibilidad del JSON (rtol = 100·κ·eps en scripts/comprobar_referencias.jl)"),
        comprobaciones = [(nombre = c.nombre, categoria = c.categoria, cumple = c.cumple)
                          for c in comprobaciones],
        resumen_comprobaciones = [cat => count(c -> c.categoria == cat, comprobaciones) for cat in categorias],
    )
    documento = merge(documento, extra)          # bloques propios del benchmark (p. ej., `limite`)
    return escribir_referencia(joinpath(raiz, "data", "referencia", id * ".json"), documento;
                               generador = generador, fecha = fecha, raiz = raiz,
                               condicion = condicion, entradas = ficheros)
end
