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

using FIM

# Contraste |valor − referencia| ≤ atol + rtol·|referencia|, con su registro.
function contraste(nombre, categoria, valor, referencia; atol, rtol)
    return (; nombre, categoria, valor, referencia,
            tolerancia = maximum(atol .+ rtol .* abs.(referencia)),
            cumple = concuerda(valor, referencia; atol, rtol))
end
booleana(nombre, categoria, cumple) =
    (; nombre, categoria, valor = NaN, referencia = NaN, tolerancia = 0.0, cumple)

# Equilibrio global Σ(r + f) = 0 en traslaciones (consistencia interna: se
# cumple por construcción, r = K u − f) con la cota de una resolución estable.
function equilibrio_global(K, u, r, f, gdl_X, gdl_Y)
    cota = cota_residuo(K, u, f)
    t = r .+ f
    return [contraste("suma de fuerzas X", "consistencia_interna", sum(t[gdl_X]), 0.0;
                      atol = sum(cota[gdl_X]), rtol = 0.0),
            contraste("suma de fuerzas Y", "consistencia_interna", sum(t[gdl_Y]), 0.0;
                      atol = sum(cota[gdl_Y]), rtol = 0.0)]
end

# ---------------------------------------------------------------------------
# B-03 · Muelles en serie
# ---------------------------------------------------------------------------

const DATOS_B03 = (k1 = 3.0e5, k2 = 1.5e5, F = 1.2e3)   # N/m, N/m, N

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
    return (; K, f, u, r, N1, N2, diagnostico = diagnosticar_rigidez(K, [1]))
end

function comprobar_b03(sol, ref; k1, k2, F)
    rtol = rtol_resolucion(sol.diagnostico.condicion)
    du, df = abs(F) / min(k1, k2), abs(F)              # escalas: desplazamiento y fuerza
    VI = "verificacion_independiente"
    c = [contraste("u2 frente a F/k1", VI, sol.u[2], ref.u2; atol = rtol * du, rtol),
         contraste("u3 frente a F(1/k1 + 1/k2)", VI, sol.u[3], ref.u3; atol = rtol * du, rtol),
         contraste("esfuerzo del muelle 1 = F", VI, sol.N1, ref.N1; atol = rtol * df, rtol),
         contraste("esfuerzo del muelle 2 = F", VI, sol.N2, ref.N2; atol = rtol * df, rtol),
         contraste("reacción en 1 = −F", VI, sol.r[1], ref.R1; atol = rtol * df, rtol),
         contraste("energía ½uᵀKu frente a F²(1/k1 + 1/k2)/2", VI, sol.u' * sol.K * sol.u / 2, ref.U;
                   atol = rtol * abs(F) * du, rtol),
         booleana("muelles traccionados (N > 0) con F > 0", "signos", sol.N1 > 0 && sol.N2 > 0)]
    cota = cota_residuo(sol.K, sol.u, sol.f)
    push!(c, contraste("suma de fuerzas", "consistencia_interna", sum(sol.r .+ sol.f), 0.0;
                       atol = sum(cota), rtol = 0.0))
    return c
end

# ---------------------------------------------------------------------------
# B-04 · Barra empotrada–libre con carga axial
# ---------------------------------------------------------------------------

const DATOS_B04 = (L = 2.0, E = 210e9, A = 3e-4, P = 1.0e4)   # m, Pa, m², N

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

function comprobar_b04(sol, ref; L, E, A, P)
    rtol = rtol_resolucion(sol.diagnostico.condicion)
    δ = abs(P) * L / (E * A)
    VI = "verificacion_independiente"
    g = sol.gdl
    c = [contraste("alargamiento del extremo frente a PL/(EA)", VI, sol.u[g[2, 1]], ref.delta; atol = rtol * δ, rtol),
         contraste("N frente a P", VI, sol.N, ref.N; atol = rtol * abs(P), rtol),
         contraste("reacción X en el empotramiento", VI, sol.r[g[1, 1]], ref.R.X; atol = rtol * abs(P), rtol),
         contraste("reacción Y en el empotramiento", VI, sol.r[g[1, 2]], ref.R.Y; atol = rtol * abs(P), rtol),
         contraste("energía ½fᵀu frente a Pδ/2", VI, sol.f' * sol.u / 2, ref.U; atol = rtol * abs(P) * δ, rtol),
         booleana("barra traccionada (N > 0) con P > 0", "signos", sol.N > 0)]
    append!(c, equilibrio_global(sol.K, sol.u, sol.r, sol.f, g[:, 1], g[:, 2]))
    return c
end

# ---------------------------------------------------------------------------
# B-06 · Celosía simétrica de dos barras
# ---------------------------------------------------------------------------

const DATOS_B06 = (L = 2.0, E = 210e9, A = 3e-4, P = 1.0e4, theta = π / 6)

function resolver_b06(; L, E, A, P, theta)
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
    return (; coord, gdl, K, f, u, r, N, diagnostico = diagnosticar_rigidez(K, prescritos))
end

function comprobar_b06(sol, ref; L, E, A, P, theta)
    rtol = rtol_resolucion(sol.diagnostico.condicion)
    δ = abs(P) * L / (E * A * sin(theta)^2)       # escala de desplazamientos
    VI = "verificacion_independiente"
    g = sol.gdl
    c = [contraste("N de las dos barras frente a −P/(2 sen θ)", VI, sol.N, fill(ref.N, 2); atol = rtol * abs(P), rtol),
         contraste("descenso del vértice frente a PL/(2EA sen²θ)", VI, sol.u[g[3, 2]], ref.v_vertice;
                   atol = rtol * δ, rtol),
         contraste("desplazamiento horizontal del vértice nulo (simetría)", VI, sol.u[g[3, 1]], 0.0;
                   atol = rtol * δ, rtol = 0.0),
         contraste("reacciones del apoyo izquierdo", VI, sol.r[g[1, :]], [ref.R_izq.X, ref.R_izq.Y];
                   atol = rtol * abs(P), rtol),
         contraste("reacciones del apoyo derecho", VI, sol.r[g[2, :]], [ref.R_der.X, ref.R_der.Y];
                   atol = rtol * abs(P), rtol),
         contraste("energía ½fᵀu frente a Pδ/2", VI, sol.f' * sol.u / 2, ref.U; atol = rtol * abs(P) * δ, rtol),
         booleana("barras comprimidas (N < 0) con la carga hacia abajo", "signos", all(<(0), sol.N))]
    append!(c, equilibrio_global(sol.K, sol.u, sol.r, sol.f, g[:, 1], g[:, 2]))
    return c
end

# ---------------------------------------------------------------------------
# B-08 · Voladizo con carga puntual en el extremo (n elementos)
# ---------------------------------------------------------------------------

const DATOS_B08 = (L = 2.0, E = 210e9, A = 2e-3, I = 4e-6, P = 5.0e3, n = 4)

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
    return (; x, coord, gdl, K, f, u, r, esf, diagnostico = diagnosticar_rigidez(K, gdl[1, :]))
end

function comprobar_b08(sol, ref; L, E, I, P)
    rtol = rtol_resolucion(sol.diagnostico.condicion)
    δ = abs(P) * L^3 / (3 * E * I)
    VI = "verificacion_independiente"
    g = sol.gdl
    M_i = [s.M[1] for s in sol.esf]          # M en el nudo i de cada elemento
    V = [s.V[1] for s in sol.esf]
    c = [contraste("flechas nodales frente a −Px²(3L − x)/(6EI)", VI, sol.u[g[:, 2]], ref.v;
                   atol = rtol * δ, rtol),
         contraste("giros nodales frente a −Px(2L − x)/(2EI)", VI, sol.u[g[:, 3]], ref.phi;
                   atol = rtol * δ / L, rtol),
         contraste("V = −P en todos los elementos", VI, V, fill(ref.V, length(V)); atol = rtol * abs(P), rtol),
         contraste("M en los nudos frente a −P(L − x)", VI, M_i, ref.M[1:end-1]; atol = rtol * abs(P) * L, rtol),
         contraste("M en el extremo libre = 0", VI, sol.esf[end].M[end], 0.0; atol = rtol * abs(P) * L, rtol = 0.0),
         contraste("reacción vertical P", VI, sol.r[g[1, 2]], ref.R.Y; atol = rtol * abs(P), rtol),
         contraste("momento de reacción PL antihorario", VI, sol.r[g[1, 3]], ref.R.M; atol = rtol * abs(P) * L, rtol),
         contraste("energía ½fᵀu frente a P²L³/(6EI)", VI, sol.f' * sol.u / 2, ref.U; atol = rtol * abs(P) * δ, rtol),
         booleana("M < 0 en el empotramiento (tracciona la fibra superior)", "signos", M_i[1] < 0),
         booleana("el extremo baja y gira en sentido horario", "signos",
                  sol.u[g[end, 2]] < 0 && sol.u[g[end, 3]] < 0)]
    append!(c, equilibrio_global(sol.K, sol.u, sol.r, sol.f, g[:, 1], g[:, 2]))
    return c
end

# ---------------------------------------------------------------------------
# Escritura de la referencia JSON de un benchmark (la usan los generadores)
# ---------------------------------------------------------------------------

"""
    escribir_benchmark(id, titulo; datos, unidades, analitica, matricial,
                       comprobaciones, condicion, generador, raiz, fecha)

Comprueba que todas las `comprobaciones` se cumplen (si no, lanza un error y
no escribe nada) y escribe `data/referencia/<id>.json` con
`escribir_referencia`. Los datos son sintéticos (clase SIN, ADR-007); los
resultados, numéricos (NUM). `condicion` es el κ de la rigidez reducida
escalada: fija la tolerancia de reproducibilidad (rtol = 100·κ·eps).
"""
function escribir_benchmark(id, titulo; datos, unidades, analitica, matricial,
                            comprobaciones, condicion, generador, raiz, fecha)
    fallos = [c.nombre for c in comprobaciones if !c.cumple]
    isempty(fallos) || error("$id: comprobaciones no superadas: $(join(fallos, "; "))")
    ficheros = [joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"),
                joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl")]
    documento = (
        benchmark = uppercase(id[1:1]) * "-" * id[2:end],
        titulo = titulo,
        catalogo = "planificacion/benchmarks.md",
        aviso = "Datos sintéticos de prueba (clase SIN, ADR-007); no son datos del colector.",
        clases_de_dato = (datos = "SIN", analitica = "NUM", matricial = "NUM"),
        datos = datos,
        unidades = unidades,
        analitica = analitica,
        matricial = matricial,
        tolerancias = (
            criterio = "|a − b| ≤ atol + rtol·|b| (b: referencia analítica)",
            condicion_K_reducida_escalada = condicion,
            rtol = rtol_resolucion(condicion),
            justificacion = "rtol = 10·κ·eps + 50·eps (rtol_resolucion); atol = rtol × magnitud característica de cada resultado",
        ),
        comprobaciones = [(nombre = c.nombre, categoria = c.categoria, cumple = c.cumple)
                          for c in comprobaciones],
    )
    return escribir_referencia(joinpath(raiz, "data", "referencia", id * ".json"), documento;
                               generador = generador, fecha = fecha, raiz = raiz,
                               condicion = condicion, entradas = ficheros)
end
