# resolver: partición, contorno no homogéneo, comprobaciones previas y
# diagnóstico de mecanismos (tests científicos y de robustez).

using LinearAlgebra

mensaje(e) = sprint(showerror, e)

@testset "Resolución por partición" begin

    @testset "Muelles en serie (B-03): solución exacta y reacción" begin
        # Nodo 1 fijo, muelles k1 (1–2) y k2 (2–3), fuerza F en 3.
        k1, k2, F = 3.0e5, 1.5e5, 1.2e3
        K = zeros(3, 3)
        ensamblar!(K, [1, 2], [k1 -k1; -k1 k1])
        ensamblar!(K, [2, 3], [k2 -k2; -k2 k2])
        u, r = resolver(K, [0.0, 0.0, F], [1])
        # Analítica: u₃ = F(1/k1 + 1/k2), u₂ = F/k1, reacción −F.
        κ = diagnosticar_rigidez(K, [1]).condicion
        rtol = 10κ * eps() + 50eps()
        @test concuerda(u[2], F / k1; atol = rtol * F / k1, rtol)
        @test concuerda(u[3], F * (1 / k1 + 1 / k2); atol = rtol * F / k1, rtol)
        @test concuerda(r[1], -F; atol = rtol * F, rtol)
        @test u[1] === 0.0
    end

    @testset "Desplazamiento prescrito no nulo" begin
        # Barra de 2 tramos iguales, extremos con u = 0 y u = δ: lineal.
        k, δ = 2.0e6, 1.0e-3
        K = zeros(3, 3)
        ensamblar!(K, [1, 2], [k -k; -k k]); ensamblar!(K, [2, 3], [k -k; -k k])
        u, r = resolver(K, zeros(3), [1, 3], [0.0, δ])
        @test u[3] === δ
        @test concuerda(u[2], δ / 2; atol = 100eps() * δ, rtol = 100eps())
        @test concuerda(r[3], k * δ / 2; atol = 100eps() * k * δ, rtol = 100eps())
        @test concuerda(r[1] + r[3], 0.0; atol = 100eps() * k * δ, rtol = 0.0)
    end

    @testset "Entradas no válidas" begin
        K = [2.0 -1.0; -1.0 2.0]
        @test_throws DimensionMismatch resolver(K, zeros(3), Int[])
        @test_throws DimensionMismatch resolver(K, zeros(2), [1], [0.0, 1.0])
        @test_throws ArgumentError resolver(K, zeros(2), [1, 1], [0.0, 0.0])
        @test_throws ArgumentError resolver(K, zeros(2), [3])
        @test_throws ArgumentError resolver(K, [NaN, 0.0], Int[])
        # No simétrica.
        e = try resolver([2.0 -1.0; -0.5 2.0], zeros(2), Int[]) catch e; e end
        @test e isa ArgumentError && occursin("no es simétrica", mensaje(e))
        # Diagonal negativa o indefinida.
        @test_throws ArgumentError resolver([-1.0 0.0; 0.0 1.0], zeros(2), Int[])
        @test_throws ArgumentError resolver([1.0 2.0; 2.0 1.0], zeros(2), Int[])
    end

    @testset "Grado de libertad sin rigidez" begin
        # Barra articulada con 3 gdl por nodo: el giro no tiene rigidez.
        gdl = numerar_gdl(2, 3)
        K = zeros(6, 6)
        ensamblar!(K, gdl_elemento(gdl, (1, 2); componentes = 1:2),
                   rigidez_barra2d([0.0, 1.0], [0.0, 0.0]; E = 1e9, A = 1e-4))
        f = zeros(6); f[4] = 1.0
        e = try resolver(K, f, [1, 2, 3, 5]) catch e; e end
        @test e isa MecanismoError
        @test e.gdl == [6]
        @test occursin("gdl [6]", mensaje(e)) && occursin("sin rigidez", mensaje(e))
        e = try resolver(K, f, [1, 2, 3, 5]; gdl) catch e; e end
        @test occursin("(nudo 2, φ)", mensaje(e))
    end

    @testset "Mecanismo con k_φ = 0: mensaje razonado y modo" begin
        # Voladizo A–B con apoyo articulado en A y muelle de giro k_φ = 0:
        # gira como sólido rígido alrededor de A.
        L, E, A, I = 2.0, 210e9, 2e-3, 4e-6
        gdl = numerar_gdl(2, 3)
        K = zeros(6, 6)
        ensamblar!(K, gdl_elemento(gdl, (1, 2)), rigidez_viga2d([0.0, L], [0.0, 0.0]; E, A, I))
        ensamblar!(K, [3], fill(0.0, 1, 1))              # k_φ = 0
        f = zeros(6); f[5] = -1.0e3
        d = diagnosticar_rigidez(K, [1, 2])
        @test d.rango == 3 && d.condicion == Inf && size(d.modos, 2) == 1
        # Sin numeración ni coordenadas: modo por gdl globales.
        e = try resolver(K, f, [1, 2]) catch e; e end
        @test e isa MecanismoError
        @test occursin("rango 3", mensaje(e)) && occursin("(gdl 5): 1.0", mensaje(e))
        # Con ellas: nudos, componentes y giro rígido alrededor del nudo 1.
        coord = [0.0 0.0; L 0.0]
        e = try resolver(K, f, [1, 2]; gdl, coord) catch e; e end
        @test occursin("giro rígido de los nudos 1, 2 alrededor del nudo 1", mensaje(e))
        @test occursin("(nudo 2, u_Y): 1.0", mensaje(e))
        @test !occursin("k_φ", mensaje(e))          # nada de texto fijo ajeno al caso
        # El modo es el giro rígido alrededor de A: φ_A = φ_B = θ, v_B = Lθ, u_B = 0.
        @test e.gdl == [3, 5, 6]
        # Precisión del autovector ≈ eps·λ_max/separación; K̃ tiene separación
        # O(1) entre el autovalor nulo y el resto, así que 1e3·eps sobra.
        m = d.modos[:, 1]
        @test isapprox(m[3], m[6]; atol = 1e3eps())
        @test isapprox(m[5], L * m[3]; atol = 1e3eps() * L)
        @test abs(m[4]) <= 1e3eps() * L
        # Con k_φ > 0 deja de ser mecanismo y reproduce el voladizo con giro elástico.
        kφ = 1.0e6
        ensamblar!(K, [3], fill(kφ, 1, 1))
        u, r = resolver(K, f, [1, 2])
        P = 1.0e3
        v_ref = -(P * L^3 / (3E * I) + P * L * L / kφ)     # flexión + giro rígido P·L/k_φ
        κ = diagnosticar_rigidez(K, [1, 2]).condicion
        rtol = 10κ * eps() + 50eps()
        @test concuerda(u[5], v_ref; atol = rtol * abs(v_ref), rtol)

        # Casi mecanismo (H11): k_φ minúsculo → aviso con el modo, sin error.
        K2 = zeros(6, 6)
        ensamblar!(K2, gdl_elemento(gdl, (1, 2)), rigidez_viga2d([0.0, L], [0.0, 0.0]; E, A, I))
        ensamblar!(K2, [3], fill(1e-3, 1, 1))
        @test_logs (:warn, r"casi mecanismo.*alrededor del nudo 1") resolver(K2, f, [1, 2]; gdl, coord)
        # Sin aviso cuando está bien condicionada.
        @test_logs resolver(K, f, [1, 2]; gdl, coord)
    end

    @testset "Varios modos de mecanismo e identificación" begin
        # Viga libre (sin apoyos): 3 modos rígidos, todos descritos.
        L, E, A, I = 2.0, 210e9, 2e-3, 4e-6
        gdl = numerar_gdl(2, 3); coord = [0.0 0.0; L 0.0]
        K = rigidez_viga2d([0.0, L], [0.0, 0.0]; E, A, I)
        e = try resolver(K, zeros(6), Int[]; gdl, coord) catch e; e end
        @test occursin("rango 3, con 3 modo(s)", mensaje(e))
        @test occursin("Modo 1", mensaje(e)) && occursin("Modo 3", mensaje(e))
        # identificar_modo: traslación, giro alrededor de un punto y cadena.
        @test identificar_modo([1.0, 0, 0, 1, 0, 0], gdl, coord).tipo === :traslacion
        g = identificar_modo([0.0, -1, 1, 0, 1, 1], gdl, coord)    # θ = 1 alrededor de (1, 0)
        @test g.tipo === :giro && g.nudo_centro === nothing && all(isapprox.(g.centro, (1.0, 0.0); atol = 1e-12))
        @test identificar_modo([0.0, 0, 1, 0, 0, -1], gdl, coord).tipo === :otro
    end
end
