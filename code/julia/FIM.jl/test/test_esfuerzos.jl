# Esfuerzos internos y convenio de signos (ADR-010, ADR-012 §4).
#
# Tolerancias: rtol = 1e3·eps. Cada esfuerzo sale de unas decenas de
# operaciones sobre datos exactos o de una transformación ortogonal, sin
# resolver sistemas (κ = 1): el redondeo es ≲ 50·eps; ×20 de margen.
# atol = rtol × escala de la magnitud (P o P·L) para las componentes nulas.

using LinearAlgebra

const RTOL_ESF = 1e3 * eps()

@testset "Esfuerzos (ADR-010)" begin
    E, A, I, L, P = 210e9, 2e-3, 4e-6, 2.0, 5e3

    @testset "Voladizo de convenio-signos.md §2" begin
        # Empotrado en i, P hacia abajo en j: V = −P, M_i = −PL, M_j = 0, N = 0.
        # Desplazamientos exactos de Euler–Bernoulli: v_j = −PL³/3EI, φ_j = −PL²/2EI.
        ue = [0.0, 0.0, 0.0, 0.0, -P * L^3 / (3E * I), -P * L^2 / (2E * I)]
        s = esfuerzos_viga2d([0.0, L], [0.0, 0.0], ue; E, A, I, n = 5)
        @test s.x ≈ [0, L / 4, L / 2, 3L / 4, L]
        @test concuerda(s.V, fill(-P, 5); atol = RTOL_ESF * P, rtol = RTOL_ESF)
        @test concuerda(s.M, -P .* (L .- s.x); atol = RTOL_ESF * P * L, rtol = RTOL_ESF)
        @test concuerda(s.N, zeros(5); atol = RTOL_ESF * P, rtol = 0.0)
        @test s.M[1] < 0                                  # tracciona la fibra superior
        # dM/dx̄ = −V
        @test concuerda(diff(s.M) ./ diff(s.x), -s.V[1:4]; atol = RTOL_ESF * P, rtol = RTOL_ESF)
    end

    @testset "Esfuerzos = acciones nodales según la tabla de ADR-010" begin
        # N_i = −f̄₁, V_i = −f̄₂, M_i = −f̄₃; N_j = f̄₄, V_j = f̄₅, M_j = f̄₆, con
        # f̄ = K̄ T u_e. Contraste independiente de la vía de las derivadas de
        # Hermite (N = EA ū′, M = EI v̄″, V = −EI v̄‴, como beam2s de CALFEM).
        ex, ey = [0.3, 1.5], [-0.2, 1.4]
        Le = hypot(1.2, 1.6)
        ue = [1.2e-4, -3.1e-4, 2.0e-3, -0.7e-4, 4.4e-4, -1.5e-3]
        fb = rigidez_local_viga2d(E, A, I, Le) * (transformacion_viga2d(ex, ey) * ue)
        s = esfuerzos_viga2d(ex, ey, ue; E, A, I)
        esc = maximum(abs, fb)
        @test concuerda([s.N[1], s.V[1], s.M[1]], -fb[1:3]; atol = RTOL_ESF * esc, rtol = RTOL_ESF)
        @test concuerda([s.N[2], s.V[2], s.M[2]], fb[4:6]; atol = RTOL_ESF * esc, rtol = RTOL_ESF)
    end

    @testset "Invertir i→j: N y V se conservan, M cambia de signo (B-23, parcial)" begin
        ex, ey = [0.0, 2.8 * cosd(25)], [0.0, 2.8 * sind(25)]
        ue = [0.0, 0.0, 0.0, 1.0e-4, -2.5e-3, -1.2e-3]
        s = esfuerzos_viga2d(ex, ey, ue; E, A, I, n = 4)
        r = esfuerzos_viga2d(reverse(ex), reverse(ey), ue[[4, 5, 6, 1, 2, 3]]; E, A, I, n = 4)
        esc = maximum(abs, s.M)
        @test concuerda(r.N, s.N; atol = RTOL_ESF * maximum(abs, s.N), rtol = RTOL_ESF)
        @test concuerda(r.V, s.V; atol = RTOL_ESF * maximum(abs, s.V), rtol = RTOL_ESF)
        @test concuerda(r.M, -reverse(s.M); atol = RTOL_ESF * esc, rtol = RTOL_ESF)
    end

    @testset "Axil: tracción positiva" begin
        # Barra 3-4-5 que se alarga Δ: N = EAΔ/L > 0.
        Δ = 1.0e-4
        ue = [0.0, 0.0, 0.6Δ, 0.8Δ]
        N = esfuerzos_barra2d([0.0, 3.0], [0.0, 4.0], ue; E, A)
        @test N > 0
        @test concuerda(N, E * A * Δ / 5; atol = 0.0, rtol = RTOL_ESF)
        # Un desplazamiento perpendicular no produce axil (pequeños desplazamientos).
        @test abs(esfuerzos_barra2d([0.0, 3.0], [0.0, 4.0], [0.0, 0.0, -0.8Δ, 0.6Δ]; E, A)) <=
              RTOL_ESF * E * A * Δ / 5
        # Viga-pórtico acortada: N < 0.
        s = esfuerzos_viga2d([0.0, L], [0.0, 0.0], [0.0, 0.0, 0.0, -Δ, 0.0, 0.0]; E, A, I)
        @test all(s.N .< 0)
        @test concuerda(s.N, fill(-E * A * Δ / L, 2); atol = 0.0, rtol = RTOL_ESF)
        @test_throws DimensionMismatch esfuerzos_barra2d([0.0, 1.0], [0.0, 0.0], zeros(3); E, A)
        @test_throws ArgumentError esfuerzos_viga2d([0.0, 1.0], [0.0, 0.0], zeros(6); E, A, I, n = 1)
    end
end
