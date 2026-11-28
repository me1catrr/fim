# B-13 · Brazo en voladizo reforzado con un tirante, resuelto con FIM.jl
# (método directo de rigidez), y comprobaciones contra una solución de
# referencia que se recibe como dato.
#
# Lo usan test/test_b13.jl y code/julia/referencia/generar_b13.jl. Las
# regiones `#region … #endregion` pueden mostrarse en el libro con el
# shortcode `codigo` (el fichero está probado por test/test_b13.jl).
#
# Modelo (sistema computacional 2D, ADR-012; coordenadas en m):
#   A = (0, 0)  empotramiento del brazo (o apoyo con muelle de giro k_φ);
#   B = (L, 0)  extremo del brazo, unido al tirante por una articulación;
#   C = (0, h)  anclaje articulado del tirante.
# Elementos: brazo A→B viga-pórtico (E, A, I); tirante C→B barra
# articulada (Et, At). Carga: P hacia abajo en B. En globales físicos,
# z = −X₂D e y = Y₂D: el brazo se orienta alejándose del apoyo (ADR-012 §4).

using FIM
using LinearAlgebra: dot

#region datos
# Datos sintéticos de prueba (clase SIN, ADR-007); los mismos de la
# verificación preliminar de la derivación (§6). No son datos del colector.
const DATOS_B13 = (L = 2.0,       # m, longitud del brazo
                   h = 1.0,       # m, altura del anclaje del tirante
                   E = 210e9,     # Pa, módulo del brazo
                   A = 2e-3,      # m², área del brazo
                   I = 4e-6,      # m⁴, inercia del brazo
                   Et = 210e9,    # Pa, módulo del tirante
                   At = 3e-4,     # m², área del tirante
                   P = 5e3)       # N, carga en B (hacia abajo)
#endregion

"""
    modelo_b13(; L, h, E, A, I, Et, At, P, kphi = Inf, con_tirante = true)

Ensambla K y f de B-13. `kphi` [N·m/rad] es la rigidez del muelle de giro
en A (`Inf`: empotramiento). `con_tirante = false` elimina el tirante
(voladizo de B-08).
"""
function modelo_b13(; L, h, E, A, I, Et, At, P, kphi = Inf, con_tirante = true)
    #region modelo
    coord = [0.0 0.0     # nodo 1 = A
             L   0.0     # nodo 2 = B
             0.0 h]      # nodo 3 = C
    gdl = numerar_gdl(3, 3)          # (u_X, u_Y, φ) por nodo → 9 gdl
    K = zeros(9, 9)
    f = zeros(9)

    brazo = (1, 2)                   # viga-pórtico A → B
    ex, ey = coordenadas_elemento(coord, brazo)
    g_brazo = gdl_elemento(gdl, brazo)
    ensamblar!(K, g_brazo, rigidez_viga2d(ex, ey; E = E, A = A, I = I))

    tirante = (3, 2)                 # barra articulada C → B: solo (u_X, u_Y)
    ext, eyt = coordenadas_elemento(coord, tirante)
    g_tirante = gdl_elemento(gdl, tirante; componentes = 1:2)
    if con_tirante
        ensamblar!(K, g_tirante, rigidez_barra2d(ext, eyt; E = Et, A = At))
    end

    f[gdl[2, 2]] = -P                # P hacia abajo en B

    # Contorno: A con traslaciones fijas; C articulado fijo (su giro no lo
    # usa ningún elemento, así que se prescribe para que no quede sin rigidez).
    prescritos = [gdl[1, 1], gdl[1, 2], gdl[3, 1], gdl[3, 2], gdl[3, 3]]
    if isinf(kphi)
        push!(prescritos, gdl[1, 3])                 # empotramiento en A
    else
        ensamblar!(K, [gdl[1, 3]], fill(Float64(kphi), 1, 1))   # muelle de giro en A
    end
    #endregion
    datos = (; L, h, E, A, I, Et, At, P, kphi)
    return (; coord, gdl, K, f, prescritos, g_brazo, g_tirante, ex, ey, ext, eyt,
            con_tirante, datos)
end

"""
    resolver_b13(; datos..., kphi = Inf, con_tirante = true) -> NamedTuple

Resuelve B-13 con FIM.jl y devuelve desplazamientos, esfuerzos, reacciones,
energías y el diagnóstico de la rigidez reducida.
"""
function resolver_b13(; kwargs...)
    m = modelo_b13(; kwargs...)
    E, A, I, Et, At, kphi = m.datos.E, m.datos.A, m.datos.I, m.datos.Et, m.datos.At, m.datos.kphi
    #region resolucion
    u, r = resolver(m.K, m.f, m.prescritos; gdl = m.gdl, coord = m.coord)  # partición, sin inversas
    ue_brazo = extraer_desplazamientos(m.g_brazo, u)
    ue_tirante = extraer_desplazamientos(m.g_tirante, u)
    brazo = esfuerzos_viga2d(m.ex, m.ey, ue_brazo; E = E, A = A, I = I, n = 3)
    N_tirante = m.con_tirante ?
        esfuerzos_barra2d(m.ext, m.eyt, ue_tirante; E = Et, A = At) : 0.0
    #endregion
    g = m.gdl
    # Momento de reacción en A: el del empotramiento o el del muelle (−k_φ φ_A).
    M_A_reaccion = isinf(kphi) ? r[g[1, 3]] : -kphi * u[g[1, 3]]
    energia_elementos = dot(ue_brazo, rigidez_viga2d(m.ex, m.ey; E = E, A = A, I = I) * ue_brazo) / 2 +
        (m.con_tirante ? dot(ue_tirante, rigidez_barra2d(m.ext, m.eyt; E = Et, A = At) * ue_tirante) / 2 : 0.0) +
        (isinf(kphi) ? 0.0 : kphi * u[g[1, 3]]^2 / 2)
    return (; modelo = m, u, r, ue_brazo, ue_tirante, brazo, N_tirante,
            u_B = u[g[2, 1]], v_B = u[g[2, 2]], phi_B = u[g[2, 3]],
            R_A = (X = r[g[1, 1]], Y = r[g[1, 2]], M = M_A_reaccion),
            R_C = (X = r[g[3, 1]], Y = r[g[3, 2]]),
            energia = dot(u, m.K * u) / 2,             # ½ uᵀ K u
            trabajo = dot(m.f, u) / 2,                 # ½ fᵀ u
            energia_elementos,
            diagnostico = diagnosticar_rigidez(m.K, m.prescritos))
end

"""
    tolerancias_b13(sol) -> NamedTuple

Tolerancias de contraste de B-13, justificadas con el número de condición
escalado κ de la rigidez reducida (`sol.diagnostico.condicion`):

- `rtol = 10·κ·eps + 50·eps`: el error relativo de una resolución estable
  hacia atrás (Cholesky) es ≲ κ·eps; ×10 de margen; 50·eps cubren el
  redondeo de la fórmula cerrada (unas 30 operaciones).
- `atol = rtol × magnitud característica`, en las unidades de cada
  magnitud: δ_ref = PL³/(3EI) para la flecha y el alargamiento del
  tirante, PL/(EA) para el acortamiento del brazo u_B, PL²/(3EI) para los
  giros, P para las fuerzas, PL para los momentos y P·δ_ref para las
  energías. Evita falsos fallos en componentes pequeñas o nulas y cubre la
  cancelación F = P − X sen α (el error absoluto de F es proporcional a P).
"""
function tolerancias_b13(sol)
    (; L, E, A, I, P) = sol.modelo.datos
    κ = sol.diagnostico.condicion
    rtol = 10 * κ * eps(Float64) + 50 * eps(Float64)
    δref = P * L^3 / (3 * E * I)
    δaxil = P * L / (E * A)
    return (; condicion = κ, rtol,
            escala_desplazamiento = δref, escala_axil = δaxil, escala_giro = δref / L,
            escala_fuerza = P, escala_momento = P * L, escala_energia = P * δref,
            atol_desplazamiento = rtol * δref, atol_axil = rtol * δaxil, atol_giro = rtol * δref / L,
            atol_fuerza = rtol * P, atol_momento = rtol * P * L, atol_energia = rtol * P * δref)
end

"""
    comprobar_b13(sol, ref; estatica = nothing) -> Vector{NamedTuple}

Comprueba la solución matricial `sol`. Cada elemento del resultado es
`(nombre, categoria, valor, referencia, tolerancia, cumple)`, con
`tolerancia` = atol + rtol·|referencia| ya evaluada. Categorías:

- `verificacion_independiente`: contraste con información que el motor no
  usa:
  - la solución analítica `ref` (flexibilidad), recibida como dato;
  - si se da `estatica` (función X ↦ resultados de la estructura base con
    un tirante de esfuerzo X, por ejemplo `AnaliticaB13.estatica`), la
    teoría del voladizo evaluada con el X que calcula el motor: flecha,
    acortamiento y giro de B y energía de Menabrea frente a ½fᵀu;
- `consistencia_interna`: identidades que el motor cumple por construcción
  (equilibrio global Σ(K u) = 0, residuo nodal, reacciones y esfuerzos del
  brazo frente a la estática con el X del motor, alargamiento del tirante
  con la misma expresión que `esfuerzos_barra2d`, ½uᵀKu = ½fᵀu, energías
  elementales, dM/dx̄ = −V de la interpolación de Hermite). Detectan
  errores de programación o de redondeo, pero **no verifican el modelo**;
- `consistencia_analitica`: Clapeyron en la propia solución analítica;
- `contorno`, `signos` y `rigidez`.
"""
function comprobar_b13(sol, ref; estatica = nothing)
    t = tolerancias_b13(sol)
    m = sol.modelo
    (; L, Et, At) = m.datos
    rtol = t.rtol
    c = NamedTuple[]
    function cmp!(nombre, categoria, valor, referencia, atol)
        tol = atol + rtol * abs(referencia)
        push!(c, (; nombre, categoria, valor, referencia, tolerancia = tol,
                  cumple = concuerda(valor, referencia; atol, rtol)))
    end
    function booleana!(nombre, categoria, cumple)
        push!(c, (; nombre, categoria, valor = NaN, referencia = NaN, tolerancia = 0.0, cumple))
    end
    VI, CI = "verificacion_independiente", "consistencia_interna"

    # 1a. Verificación independiente: solución analítica completa.
    cmp!("X (esfuerzo del tirante) frente a la analítica", VI, sol.N_tirante, ref.X, t.atol_fuerza)
    cmp!("delta (flecha de B) frente a la analítica", VI, -sol.v_B, ref.delta, t.atol_desplazamiento)
    cmp!("u_B frente a la analítica", VI, sol.u_B, ref.u_B, t.atol_axil)
    cmp!("phi_B frente a la analítica", VI, sol.phi_B, ref.phi_B, t.atol_giro)
    cmp!("N del brazo frente a la analítica", VI, sol.brazo.N[1], ref.N_brazo, t.atol_fuerza)
    cmp!("V del brazo frente a la analítica", VI, sol.brazo.V[1], ref.V_brazo, t.atol_fuerza)
    cmp!("M en A frente a la analítica", VI, sol.brazo.M[1], ref.M_A, t.atol_momento)
    cmp!("reacción X en A frente a la analítica", VI, sol.R_A.X, ref.R_A.X, t.atol_fuerza)
    cmp!("reacción Y en A frente a la analítica", VI, sol.R_A.Y, ref.R_A.Y, t.atol_fuerza)
    cmp!("reacción M en A frente a la analítica", VI, sol.R_A.M, ref.R_A.M, t.atol_momento)
    cmp!("reacción X en C frente a la analítica", VI, sol.R_C.X, ref.R_C.X, t.atol_fuerza)
    cmp!("reacción Y en C frente a la analítica", VI, sol.R_C.Y, ref.R_C.Y, t.atol_fuerza)
    cmp!("energía ½uᵀKu frente a U analítica", VI, sol.energia, ref.U, t.atol_energia)

    # 1b. Con el X del motor y la teoría del voladizo de la estructura base
    #     (flexibilidades L³/3EI, L²/2EI y L/EA, que el motor no usa):
    #     verificación independiente de los desplazamientos de B y de la
    #     energía. Las reacciones y los esfuerzos frente a la estática con el
    #     X del motor se cumplen por construcción (r = Ku − f equilibra
    #     cualquier u y la viga de Hermite sin carga en el vano tiene V y N
    #     constantes): van a consistencia interna (H14 de la segunda revisión).
    if estatica !== nothing
        e = estatica(sol.N_tirante)
        cmp!("reacción X en A frente a la estática con X del motor", CI, sol.R_A.X, e.R_A.X, t.atol_fuerza)
        cmp!("reacción Y en A frente a la estática con X del motor", CI, sol.R_A.Y, e.R_A.Y, t.atol_fuerza)
        cmp!("reacción M en A frente a la estática con X del motor", CI, sol.R_A.M, e.R_A.M, t.atol_momento)
        cmp!("reacción X en C frente a la estática con X del motor", CI, sol.R_C.X, e.R_C.X, t.atol_fuerza)
        cmp!("reacción Y en C frente a la estática con X del motor", CI, sol.R_C.Y, e.R_C.Y, t.atol_fuerza)
        cmp!("N del brazo frente a la estática con X del motor", CI, sol.brazo.N[1], e.N_brazo, t.atol_fuerza)
        cmp!("V del brazo frente a la estática con X del motor", CI, sol.brazo.V[1], e.V_brazo, t.atol_fuerza)
        cmp!("M en A frente a la estática con X del motor", CI, sol.brazo.M[1], e.M_A, t.atol_momento)
        cmp!("delta frente a (P − X sen α)L³/(3EI) con X del motor", VI, -sol.v_B, e.delta, t.atol_desplazamiento)
        cmp!("u_B frente a −X cos α·L/(EA) con X del motor", VI, sol.u_B, e.u_B, t.atol_axil)
        cmp!("phi_B frente a −(P − X sen α)L²/(2EI) con X del motor", VI, sol.phi_B, e.phi_B, t.atol_giro)
        cmp!("½fᵀu frente a U de Menabrea con X del motor", VI, sol.trabajo, e.U, t.atol_energia)
    end

    # 2. Consistencia interna (se cumple por construcción del motor).
    cota = cota_residuo(m.K, sol.u, m.f)
    libres = sol.diagnostico.libres
    booleana!("residuo nodal en los gdl libres ≤ cota de resolución estable", CI,
              all(abs.(sol.r[libres]) .<= cota[libres]))
    total = sol.r .+ m.f                       # reacciones + cargas aplicadas
    g = m.gdl
    X, Y = m.coord[:, 1], m.coord[:, 2]
    cmp!("suma de fuerzas X (= Σ(Ku)_X)", CI, sum(total[g[:, 1]]), 0.0, sum(cota[g[:, 1]]))
    cmp!("suma de fuerzas Y (= Σ(Ku)_Y)", CI, sum(total[g[:, 2]]), 0.0, sum(cota[g[:, 2]]))
    momento = sum(X .* total[g[:, 2]] .- Y .* total[g[:, 1]] .+ total[g[:, 3]])
    cota_m = sum(abs.(X) .* cota[g[:, 2]] .+ abs.(Y) .* cota[g[:, 1]] .+ cota[g[:, 3]])
    cmp!("suma de momentos en A", CI, momento, 0.0, cota_m)
    cmp!("dM/dx̄ = −V en el brazo (Hermite)", CI,
         (sol.brazo.M[end] - sol.brazo.M[1]) / L, -sol.brazo.V[1], t.atol_fuerza)
    if m.con_tirante
        ue = sol.ue_tirante
        Lt = hypot(m.ext[2] - m.ext[1], m.eyt[2] - m.eyt[1])
        e = [(m.ext[2] - m.ext[1]) / Lt, (m.eyt[2] - m.eyt[1]) / Lt]
        alargamiento = dot(ue[3:4] - ue[1:2], e)
        cmp!("alargamiento del tirante = N·Lt/(Et·At)", CI,
             alargamiento, sol.N_tirante * Lt / (Et * At), t.atol_desplazamiento)
    end
    cmp!("Clapeyron: ½uᵀKu = ½fᵀu", CI, sol.energia, sol.trabajo, t.atol_energia)
    cmp!("suma de energías elementales = ½uᵀKu", CI, sol.energia_elementos, sol.energia, t.atol_energia)

    # 3. Consistencia de la referencia analítica.
    cmp!("analítica: ½Pδ = U (Clapeyron)", "consistencia_analitica", ref.trabajo, ref.U, t.atol_energia)

    # 4. Contorno: esencial (prescritos exactos) y natural (M = 0 en B).
    booleana!("desplazamientos prescritos exactamente nulos", "contorno",
              all(==(0.0), sol.u[m.prescritos]))
    cmp!("M = 0 en B (extremo articulado)", "contorno", sol.brazo.M[end], 0.0, t.atol_momento)

    # 5. Signos (ADR-010) y rigidez.
    if m.con_tirante
        booleana!("brazo comprimido (N < 0)", "signos", sol.brazo.N[1] < 0)
        booleana!("tirante traccionado (N > 0)", "signos", sol.N_tirante > 0)
    else
        cmp!("sin tirante, N = 0 en el brazo", "signos", sol.brazo.N[1], 0.0, t.atol_fuerza)
    end
    booleana!("V < 0 en el brazo (carga neta hacia abajo en B)", "signos", sol.brazo.V[1] < 0)
    booleana!("M < 0 en A (tracciona la fibra superior)", "signos", sol.brazo.M[1] < 0)
    booleana!("B baja y gira en sentido horario", "signos", sol.v_B < 0 && sol.phi_B < 0)
    booleana!("momento de reacción antihorario en A", "signos", sol.R_A.M > 0)
    booleana!("K simétrica bit a bit", "rigidez", m.K == transpose(m.K))
    booleana!("K reducida de rango completo", "rigidez",
              sol.diagnostico.rango == length(libres) && isfinite(t.condicion))
    return c
end
