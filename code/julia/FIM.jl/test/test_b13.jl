# B-13 de extremo a extremo: FIM.jl frente a la solución analítica
# independiente (analiticas/b13_brazo_tirante.jl), con las tolerancias de
# tolerancias_b13 (κ de la rigidez reducida escalada). Las regiones del
# ejemplo ejemplos/b13_brazo_tirante.jl pueden mostrarse en el libro.

using LinearAlgebra

const DIR_FIM = pkgdir(FIM)
include(joinpath(DIR_FIM, "analiticas", "b13_brazo_tirante.jl"))
include(joinpath(DIR_FIM, "ejemplos", "b13_brazo_tirante.jl"))

fallidas(c) = [x.nombre for x in c if !x.cumple]
# Estática de la estructura base con los datos d (analítica, independiente).
est(d) = X -> AnaliticaB13.estatica(X; d...)

@testset "B-13 · brazo con tirante" begin

    @testset "La solución analítica es independiente del motor" begin
        codigo = read(joinpath(DIR_FIM, "analiticas", "b13_brazo_tirante.jl"), String)
        sin_comentarios = join((first(split(l, '#')) for l in split(codigo, '\n')), '\n')
        @test !occursin(r"\b(using|import)\b[^\n]*\bFIM\b", sin_comentarios)
        @test !occursin("include(", sin_comentarios)
        for n in names(FIM)
            n === :FIM && continue
            @test !occursin(Regex("\\b" * string(n) * "\\b"), sin_comentarios)
        end
    end

    ana = AnaliticaB13.solucion(; DATOS_B13...)
    sol = resolver_b13(; DATOS_B13...)

    @testset "Caso base: todas las comprobaciones" begin
        c = comprobar_b13(sol, ana; estatica = est(DATOS_B13))
        @test fallidas(c) == String[]
        cats = Set(x.categoria for x in c)
        @test cats == Set(["verificacion_independiente", "consistencia_interna",
                           "consistencia_analitica", "contorno", "signos", "rigidez"])
        # H1/H14: lista exacta de nombres por categoría. Las independientes
        # usan información que el motor no usa (analítica completa o teoría
        # del voladizo con el X del motor); las internas se cumplen por
        # construcción.
        por_categoria(cat) = [x.nombre for x in c if x.categoria == cat]
        analitica = ["X (esfuerzo del tirante)", "delta (flecha de B)", "u_B", "phi_B",
                     "N del brazo", "V del brazo", "M en A", "reacción X en A",
                     "reacción Y en A", "reacción M en A", "reacción X en C",
                     "reacción Y en C"] .* " frente a la analítica"
        @test por_categoria("verificacion_independiente") == vcat(
            analitica, "energía ½uᵀKu frente a U analítica",
            "delta frente a (P − X sen α)L³/(3EI) con X del motor",
            "u_B frente a −X cos α·L/(EA) con X del motor",
            "phi_B frente a −(P − X sen α)L²/(2EI) con X del motor",
            "½fᵀu frente a U de Menabrea con X del motor")
        estatica_fe = ["reacción X en A", "reacción Y en A", "reacción M en A", "reacción X en C",
                       "reacción Y en C", "N del brazo", "V del brazo", "M en A"] .*
                      " frente a la estática con X del motor"
        @test por_categoria("consistencia_interna") == vcat(
            estatica_fe, "residuo nodal en los gdl libres ≤ cota de resolución estable",
            "suma de fuerzas X (= Σ(Ku)_X)", "suma de fuerzas Y (= Σ(Ku)_Y)",
            "suma de momentos en A", "dM/dx̄ = −V en el brazo (Hermite)",
            "alargamiento del tirante = N·Lt/(Et·At)", "Clapeyron: ½uᵀKu = ½fᵀu",
            "suma de energías elementales = ½uᵀKu")
        @test length(por_categoria("verificacion_independiente")) == 17
        @test length(por_categoria("consistencia_interna")) == 16
        # Condicionamiento y tolerancia relativa resultante (registro).
        t = tolerancias_b13(sol)
        @test 1 < t.condicion < 10
        @test t.rtol < 1e-13
    end

    @testset "Contraste con la verificación preliminar de la derivación (§6)" begin
        # Cifras publicadas con 11 cifras significativas en
        # planificacion/derivaciones/b13-brazo-tirante.md (script externo de
        # 2026-11-27): se exige coincidencia hasta la última cifra escrita, con
        # una tolerancia absoluta de media unidad en la undécima cifra de cada
        # valor (H17: su peso relativo depende de la mantisa).
        media_unidad(v) = 0.5 * 10.0^(floor(log10(abs(v))) - 10)
        for (calc, pub) in ((sol.N_tirante, 1.0528601558e4), (-sol.v_B, 9.2528965559e-4),
                            (sol.u_B, -4.4843178652e-5), (sol.energia, 2.3132241390))
            @test abs(calc - pub) <= media_unidad(pub)
        end
    end

    @testset "Rigidez global: simétrica, semidefinida, modos de sólido rígido" begin
        K = sol.modelo.K
        @test K == K'
        # Se excluye φ_C (gdl 9): ningún elemento lo usa (columna nula).
        @test all(iszero, K[:, 9])
        idx = 1:8
        Kr = K[idx, idx]
        s = 1 ./ sqrt.(diag(Kr))
        λ, V = eigen(Symmetric(s .* Kr .* s'))
        tol = 100 * 8 * eps() * maximum(λ)
        @test minimum(λ) >= -tol
        # Sin apoyos: 3 modos de sólido rígido del plano + 1 modo local: el
        # nudo C, al que solo llega una barra articulada, puede moverse
        # perpendicularmente al tirante (giro infinitesimal de CB alrededor
        # de B). Nulidad 4.
        @test count(abs.(λ) .<= tol) == 4
        coord = sol.modelo.coord
        R = zeros(8, 4)
        for n in 1:3, (k, g) in enumerate(sol.modelo.gdl[n, :])
            g > 8 && continue
            X, Y = coord[n, :]
            R[g, 1:3] = k == 1 ? [1, 0, -Y] : k == 2 ? [0, 1, X] : [0, 0, 1]
        end
        Lt = hypot(DATOS_B13.L, DATOS_B13.h)
        R[7:8, 4] = [DATOS_B13.h, DATOS_B13.L] ./ Lt     # C ⟂ a CB (CB ∝ (L, −h))
        @test all(abs.(Kr * R) .<= 100eps() .* (abs.(Kr) * abs.(R)))
        @test rank(R) == 4
        # Con el elemento viga solo (nodos A y B): exactamente 3 modos rígidos.
        Kb = rigidez_viga2d([0.0, DATOS_B13.L], [0.0, 0.0]; E = DATOS_B13.E, A = DATOS_B13.A, I = DATOS_B13.I)
        sb = 1 ./ sqrt.(diag(Kb))
        λb = eigvals(Symmetric(sb .* Kb .* sb'))
        @test count(abs.(λb) .<= 100 * 6 * eps() * maximum(λb)) == 3
    end

    @testset "Límite sin tirante (E_t A_t → 0): voladizo B-08" begin
        datos = merge(DATOS_B13, (At = 0.0,))
        a0 = AnaliticaB13.solucion(; datos...)
        s0 = resolver_b13(; DATOS_B13..., con_tirante = false)
        @test a0.X == 0
        @test a0.delta == a0.delta_sin_tirante
        @test fallidas(comprobar_b13(s0, a0; estatica = est(datos))) == String[]
        (; P, L, E, I) = DATOS_B13
        @test isapprox(-s0.v_B, P * L^3 / (3E * I); rtol = tolerancias_b13(s0).rtol)
        # Lectura física del caso base: el tirante recoge ≈ 94 % de la carga y
        # la flecha se reduce ≈ 17 veces (derivación §6).
        @test 0.93 < ana.X * ana.sen_alfa / P < 0.95
        @test 16 < a0.delta / ana.delta < 18
    end

    @testset "Límite brazo axialmente rígido (EA → ∞)" begin
        # La fórmula de la primera versión, δ = P/(k_b + k_t), es exactamente
        # el caso EA = ∞ de la solución general (identidad algebraica).
        a∞ = AnaliticaB13.solucion(; merge(DATOS_B13, (A = Inf,))...)
        @test isapprox(a∞.delta, a∞.delta_brazo_axil_rigido; rtol = 50eps())
        # Con EA finita y creciente, el motor converge a ese límite con orden 1
        # (el término despreciado es cos²α·L/(EA)).
        errores = Float64[]
        for f in (1e2, 1e3, 1e4)
            d = merge(DATOS_B13, (A = DATOS_B13.A * f,))
            s = resolver_b13(; d...)
            @test fallidas(comprobar_b13(s, AnaliticaB13.solucion(; d...); estatica = est(d))) == String[]
            push!(errores, abs(-s.v_B - a∞.delta) / a∞.delta)
        end
        @test all(isapprox.(errores[1:2] ./ errores[2:3], 10; rtol = 0.01))
    end

    @testset "Límite de apoyo rígido en B (EA, E_t A_t → ∞)" begin
        d = merge(DATOS_B13, (A = DATOS_B13.A * 1e4, At = DATOS_B13.At * 1e4))
        a = AnaliticaB13.solucion(; d...)
        s = resolver_b13(; d...)
        @test fallidas(comprobar_b13(s, a; estatica = est(d))) == String[]
        @test a.X * a.sen_alfa / DATOS_B13.P > 1 - 1e-5        # el tirante lo recoge casi todo
        @test a.delta / AnaliticaB13.solucion(; DATOS_B13...).delta < 1e-3
        # Con solo el tirante muy rígido, la rigidez de B queda dominada por
        # una dirección (la del tirante) y κ crece ≈ ∝ E_tA_t: la tolerancia
        # relativa crece con él (por eso rtol se justifica con κ y no con un
        # valor fijo) y el contraste sigue superándose.
        d6 = merge(DATOS_B13, (At = DATOS_B13.At * 1e6,))
        s6 = resolver_b13(; d6...)
        @test tolerancias_b13(s6).condicion > 1e5 * tolerancias_b13(sol).condicion
        @test fallidas(comprobar_b13(s6, AnaliticaB13.solucion(; d6...); estatica = est(d6))) == String[]
    end

    @testset "Tirante casi alineado con el brazo (h → 0)" begin
        # X sen α/P = sen²α f_b / f₁₁: el tirante deja de recoger carga cuando
        # sen α ≪ √((f_a + f_t)/f_b) ≈ 0,107 con estos datos (h ≈ 0,2 m).
        (; L, E, A, I, Et, At, P) = DATOS_B13
        sen_trans = sqrt((L / (E * A) + L / (Et * At)) / (L^3 / (3E * I)))
        @test 0.10 < sen_trans < 0.115
        for (h, prueba) in ((0.5, >(0.5)), (1e-2, <(1e-2)), (1e-5, <(1e-6)))
            d = merge(DATOS_B13, (h = h,))
            a = AnaliticaB13.solucion(; d...)
            s = resolver_b13(; d...)
            @test fallidas(comprobar_b13(s, a; estatica = est(d))) == String[]
            @test prueba(a.X * a.sen_alfa / P)
        end
        # Y la flecha tiende a la del voladizo sin tirante.
        a = AnaliticaB13.solucion(; merge(DATOS_B13, (h = 1e-5,))...)
        @test isapprox(a.delta, a.delta_sin_tirante; rtol = 1e-6)
    end

    @testset "Muelle de giro en A: k_φ = 0" begin
        # Sin tirante y con k_φ = 0, el brazo articulado en A es un mecanismo:
        # el mensaje traduce los gdl a nudos y componentes y reconoce el giro
        # rígido alrededor de A (nudo 1), con contenido propio de este caso.
        e = try resolver_b13(; DATOS_B13..., kphi = 0.0, con_tirante = false) catch e; e end
        @test e isa MecanismoError
        msg = sprint(showerror, e)
        @test occursin("rango 3", msg)
        @test occursin("giro rígido de los nudos 1, 2 alrededor del nudo 1", msg)
        @test occursin("(nudo 1, φ): 0.5", msg) && occursin("(nudo 2, u_Y): 1.0", msg) &&
              occursin("(nudo 2, φ): 0.5", msg)
        @test occursin("Falta impedir el giro alrededor del nudo 1", msg)
        @test e.gdl == [3, 5, 6]                     # φ_A, v_B, φ_B
        @test e.modo ≈ [0.5, 1.0, 0.5] atol = 1e3eps()   # v_B = L·θ con L = 2

        # Con el tirante NO es mecanismo: A–B–C es una celosía de dos barras
        # (H3). Solución analítica propia: X = P/sen α, V = M = 0.
        s = resolver_b13(; DATOS_B13..., kphi = 0.0)
        c = AnaliticaB13.solucion_celosia(; DATOS_B13...)
        t = tolerancias_b13(s)
        (; P, L, E, A) = DATOS_B13
        @test concuerda(s.N_tirante, c.X; atol = t.atol_fuerza, rtol = t.rtol)
        @test concuerda(s.brazo.N[1], c.N_brazo; atol = t.atol_fuerza, rtol = t.rtol)
        @test concuerda(s.brazo.V, zeros(3); atol = t.atol_fuerza, rtol = 0.0)
        @test concuerda(s.brazo.M, zeros(3); atol = t.atol_momento, rtol = 0.0)
        @test concuerda(s.u_B, c.u_B; atol = t.atol_axil, rtol = t.rtol)
        @test concuerda(s.v_B, c.v_B; atol = t.atol_desplazamiento, rtol = t.rtol)
        @test concuerda([s.u[3], s.phi_B], [c.phi, c.phi]; atol = t.atol_giro, rtol = t.rtol)   # giro rígido
        @test concuerda([s.R_A.X, s.R_A.Y, s.R_C.X, s.R_C.Y], [c.R_A.X, c.R_A.Y, c.R_C.X, c.R_C.Y];
                        atol = t.atol_fuerza, rtol = t.rtol)
        @test concuerda(s.trabajo, c.U; atol = t.atol_energia, rtol = t.rtol)
        @test isapprox(c.U, c.trabajo; rtol = 50eps())          # Clapeyron en la analítica
        @test s.R_A.M == 0
        @test -s.v_B > ana.delta                                 # más flexible que el empotrado
    end
end

@testset "data/referencia/b13.json coincide con el motor" begin
    # El JSON versionado (ADR-002) contiene lo que calcula hoy el motor. La
    # tolerancia es la de reproducibilidad entre plataformas, la misma de
    # scripts/comprobar_referencias.jl (rtol = 100·κ·eps, con κ =
    # metadatos.condicion), no una tolerancia científica.
    ruta = joinpath(FIM.raiz_repositorio(), "data", "referencia", "b13.json")
    if isfile(ruta)
        doc = leer_referencia(ruta)
        sol = resolver_b13(; DATOS_B13...)
        @test doc["metadatos"]["generador"] == "code/julia/referencia/generar_b13.jl"
        @test doc["metadatos"]["estado"] == "borrador-ia"
        @test doc["datos"]["P"] == DATOS_B13.P && doc["datos"]["I"] == DATOS_B13.I
        for (clave, valor) in (("X", sol.N_tirante), ("delta", -sol.v_B), ("u_B", sol.u_B),
                               ("phi_B", sol.phi_B), ("M_A", sol.brazo.M[1]), ("energia", sol.energia))
            @test isapprox(doc["matricial"][clave], valor;
                           rtol = 100 * doc["metadatos"]["condicion"] * eps())
        end
        @test all(c["cumple"] for c in doc["comprobaciones"])
    else
        @test_skip "data/referencia/b13.json no existe (generar con code/julia/referencia/generar_b13.jl)"
    end
end
