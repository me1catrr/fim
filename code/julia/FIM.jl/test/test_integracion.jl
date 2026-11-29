# N4: Gauss–Legendre (G-1), funciones de forma (G-2), matrices y cargas
# integradas (G-3), energía y pendiente de convergencia, y B-17, B-26 y
# B-27 (planificacion/contrato-n4.md). Requiere test_benchmarks_basicos.jl y
# test_benchmarks_distribuidas.jl.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "integracion.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "integracion.jl"))

const AI = AnaliticaIntegracion

@testset "Integración numérica y convergencia (N4)" begin

    @testset "G-1 · Gauss–Legendre sobre monomios" begin
        tol = 64eps()                                                   # contrato §5
        for n in 1:5
            ξ, w = puntos_gauss_legendre(n)
            @test length(ξ) == length(w) == n && issorted(ξ)
            @test ξ == -reverse(ξ) && w == reverse(w)                      # simetría exacta
            @test isapprox(sum(w), 2; atol = tol)
            for k in 0:2n-1                                                 # exacta hasta grado 2n − 1
                @test isapprox(sum(w .* ξ .^ k), AI.monomio(k); atol = tol, rtol = tol)
            end
            # Grado 2n: NO es exacta (el test discrimina). El error es positivo
            # (la cuadratura de Gauss subestima ∫ξ^(2n)) y muy por encima de tol.
            @test AI.monomio(2n) - sum(w .* ξ .^ (2n)) > 1e3 * tol
        end
        # integrar_gauss: cambio de variable a [a, b] y valores matriciales.
        @test isapprox(integrar_gauss(x -> 3x^2 + 1, 1.0, 3.0; n = 2), 28.0; rtol = tol)       # ∫₁³ = 26 + 2
        M = integrar_gauss(x -> [1.0 x; x x^2], 0.0, 2.0; n = 2)
        @test isapprox(M, [2.0 2.0; 2.0 8 / 3]; rtol = tol)
        @test_throws ArgumentError puntos_gauss_legendre(0)
        @test_throws ArgumentError puntos_gauss_legendre(6)
        @test_throws ArgumentError integrar_gauss(x -> x, 0.0, Inf; n = 2)
    end

    @testset "G-2 · funciones de forma" begin
        L = 1.7
        tol = 64eps()
        # Barra: N_i(x_j) = δ_ij, ΣN = 1, B = [−1, 1]/L.
        @test funciones_forma_barra(0.0, L) == [1.0 0.0] && funciones_forma_barra(L, L) == [0.0 1.0]
        for x in (0.0, 0.3, 0.9, L)
            @test isapprox(sum(funciones_forma_barra(x, L)), 1; atol = tol)
            @test derivadas_forma_barra(x, L) == [-1 / L 1 / L]
        end
        # Hermite: valores y pendientes nodales.
        H0, HL = funciones_forma_hermite(0.0, L), funciones_forma_hermite(L, L)
        @test H0 == [1.0 0.0 0.0 0.0] && isapprox(HL, [0.0 0.0 1.0 0.0]; atol = tol * L)
        # Pendientes nodales por diferencias centradas de orden 2 (error O(δ²)).
        δ = 1e-5
        dH(x) = (funciones_forma_hermite(x + δ, L) .- funciones_forma_hermite(x - δ, L)) ./ 2δ
        @test isapprox(dH(δ), [0 1 0 0]; atol = 1e-4) && isapprox(dH(L - δ), [0 0 0 1]; atol = 1e-4)
        for x in (0.0, 0.4, 1.1, L)
            H = funciones_forma_hermite(x, L)
            @test isapprox(H[1] + H[3], 1; atol = tol)                      # traslación rígida
            @test isapprox(L * H[3] + H[2] + H[4], x; atol = tol * L)        # giro rígido: v = x, φ = 1
            # Curvatura: segunda derivada de H (diferencias centradas).
            if 0.01 < x < L - 0.01
                d2 = (funciones_forma_hermite(x + 1e-4, L) .- 2funciones_forma_hermite(x, L) .+
                      funciones_forma_hermite(x - 1e-4, L)) ./ 1e-8
                @test isapprox(d2, curvatura_forma_hermite(x, L); atol = 1e-5)
            end
        end
        # Modos rígidos en el núcleo de las rigideces integradas (sección variable).
        Kb = rigidez_local_barra2d_integrada(2e11, x -> 1e-3 * (1 + x), L)
        @test norm(Kb * [1.0, 0.0, 1.0, 0.0]) <= 64eps() * opnorm(Kb)
        Kv = rigidez_local_viga2d_integrada(2e11, x -> 1e-3 * (1 + x), x -> 1e-6 * (1 + x)^3, L)
        for m in ([1.0, 0, 0, 1.0, 0, 0], [0, 1.0, 0, 0, 1.0, 0], [0, 0, 1.0, 0, L, 1.0])
            @test norm(Kv * m) <= 1e3 * eps() * opnorm(Kv) * norm(m)
        end
        @test rank(Kv) == 3 && Kv == transpose(Kv)
        @test_throws ArgumentError funciones_forma_hermite(0.1, 0.0)
        @test_throws ArgumentError rigidez_local_barra2d_integrada(2e11, x -> -1.0, L)
        @test_throws ArgumentError rigidez_local_viga2d_integrada(2e11, 1e-3, "no", L)
    end

    @testset "G-3 · K y f integrados frente a N2 (CI) y carga triangular (VI)" begin
        E, A, I, L = 2.1e11, 4e-3, 2e-5, 2.0
        tol = 64eps()
        # Consistencia interna con N2 (sección y carga constantes), con atol
        # escalado por componente: 64·eps·√(K_ii K_jj) (contrato §5).
        for (Ki, Kc) in ((rigidez_local_barra2d_integrada(E, A, L), rigidez_local_barra2d(E, A, L)),
                         (rigidez_local_viga2d_integrada(E, A, I, L), rigidez_local_viga2d(E, A, I, L)))
            d = sqrt.(abs.(diag(Kc)))
            @test all(abs.(Ki .- Kc) .<= tol .* (d * d') .+ tol .* abs.(Kc))
        end
        ex, ey = [0.0, L], [0.0, 0.0]
        fc = cargas_nodales_equivalentes_viga2d(ex, ey; qx = 300.0, qy = -500.0)
        fi = cargas_nodales_equivalentes_viga2d(ex, ey; qx = x -> 300.0, qy = x -> -500.0)
        esc = [300L, 500L, 500L^2, 300L, 500L, 500L^2]
        @test all(abs.(fi .- fc) .<= tol .* esc)
        @test isapprox(cargas_nodales_equivalentes_barra2d(ex, ey; qx = x -> 300.0),
                       cargas_nodales_equivalentes_barra2d(ex, ey; qx = 300.0); atol = tol * 300L)
        # Sin función, el camino de N2 no cambia (bit a bit).
        @test cargas_nodales_equivalentes_viga2d(ex, ey; qy = -500.0) ==
              transpose(transformacion_viga2d(ex, ey)) * [0.0, -500L / 2, -500L^2 / 12, 0.0, -500L / 2, 500L^2 / 12]
        # Carga triangular q₀x̄/L según +ȳ: VI con 3 puntos; con 2, error conocido.
        q0 = 1000.0
        ref = AI.triangular_hermite(q0, L)
        f3 = cargas_nodales_equivalentes_viga2d(ex, ey; qy = x -> q0 * x / L, n_gauss = 3)
        f2 = cargas_nodales_equivalentes_viga2d(ex, ey; qy = x -> q0 * x / L, n_gauss = 2)
        escT = q0 .* [L, L^2, L, L^2]
        @test all(abs.(f3[[2, 3, 5, 6]] .- ref) .<= tol .* escT) && f3[[1, 4]] == [0.0, 0.0]
        @test any(abs.(f2[[2, 3, 5, 6]] .- ref) .> 1e6 .* tol .* escT)
        # En un elemento inclinado, la resultante de una carga transversal
        # lineal es su integral (q₀L/2) en la dirección ȳ.
        β = 0.6; exi, eyi = [0.0, L * cos(β)], [0.0, L * sin(β)]
        fg = cargas_nodales_equivalentes_viga2d(exi, eyi; qy = x -> q0 * x / L)
        @test isapprox([fg[1] + fg[4], fg[2] + fg[5]], q0 * L / 2 .* [-sin(β), cos(β)]; atol = 1e3eps() * q0 * L)
        # Esfuerzos con cargas que son función: error claro (contrato §7).
        @test_throws ArgumentError esfuerzos_viga2d(ex, ey, zeros(6); E, A, I, qy = x -> 1.0)
        @test_throws ArgumentError esfuerzos_barra2d(ex, ey, zeros(4); E, A, qx = x -> 1.0, n = 3)
        @test_throws ArgumentError cargas_nodales_equivalentes_viga2d(ex, ey; qy = x -> NaN)
    end

    @testset "energia_deformacion y pendiente_convergencia" begin
        K = [4.0 1.0; 1.0 3.0]; u = [0.5, -0.25]
        @test energia_deformacion(K, u) == dot(u, K * u) / 2
        @test_throws DimensionMismatch energia_deformacion(K, [1.0])
        # Datos exactos e = C h^p: pendiente p y residuo ≈ 0.
        h = [0.5, 0.25, 0.125, 0.0625]
        p, r = pendiente_convergencia(h, 3.0 .* h .^ 2)
        @test isapprox(p, 2; atol = 1e-12) && r < 1e-12
        @test_throws ArgumentError pendiente_convergencia(h[1:2], h[1:2])
        @test_throws ArgumentError pendiente_convergencia(h, [1.0, 0.0, 1.0, 1.0])
        @test_throws ArgumentError pendiente_convergencia(fill(0.1, 3), [1.0, 2.0, 3.0])
        @test_throws DimensionMismatch pendiente_convergencia(h, h[1:3])
    end

    @testset "B-17 · barra con carga lineal (nodos exactos, U − U_h ∝ h²)" begin
        c, serie, ref = comprobar_b17(; DATOS_B17...)
        @test sin_fallos(c) == String[]
        @test isapprox(ref.U, DATOS_B17.q0^2 * DATOS_B17.L^3 / (15DATOS_B17.E * DATOS_B17.A); rtol = 4eps())
        # Metatests: E en todos los elementos ×1,01 (solo en el motor): fallan
        # todas las VI y nada más. Con 1 punto de Gauss en la carga (grado 2,
        # no exacta), fallan los desplazamientos nodales exactos.
        for x in comprobar_b17(; DATOS_B17..., fE = 1.01)[1]
            @test x.cumple == (x.categoria != VI)
        end
        c1 = comprobar_b17(; DATOS_B17..., n_gauss = 1)[1]
        @test all(!x.cumple for x in c1 if startswith(x.nombre, "desplazamientos nodales exactos"))
    end

    @testset "B-26 · barra de sección lineal" begin
        c, se, ref = comprobar_b26(; DATOS_B26...)
        @test sin_fallos(c) == String[]
        # Analítica frente a la integral ∫ P/(E A) por Simpson (independiente).
        d = DATOS_B26
        m = 2000; hs = d.L / m
        g(x) = d.P / (d.E * d.A0 * (1 - d.c * x / d.L))
        S = hs / 3 * (g(0.0) + g(d.L) + sum((isodd(k) ? 4 : 2) * g(k * hs) for k in 1:m-1))
        @test isapprox(ref.u_L, S; rtol = 1e-12)
        for x in comprobar_b26(; DATOS_B26..., fE = 1.01)[1]
            @test x.cumple == (x.categoria != VI)
        end
    end

    @testset "B-27 · voladizo de canto variable" begin
        c, se, ref, sub = comprobar_b27(; DATOS_B27...)
        @test sin_fallos(c) == String[]
        d = DATOS_B27
        # Analítica frente a Simpson (independiente) y límite c → 0 (serie).
        m = 4000; hs = d.L / m
        g(x) = d.P * (d.L - x)^2 / (d.E * d.I0 * (1 - d.c * x / d.L)^3)
        S = hs / 3 * (g(0.0) + g(d.L) + sum((isodd(k) ? 4 : 2) * g(k * hs) for k in 1:m-1))
        @test isapprox(ref.delta, S; rtol = 1e-12)
        δ0 = AI.b27(; L = d.L, E = d.E, I0 = d.I0, c = 1e-3, P = d.P).delta
        serie_c = d.P * d.L^3 / (d.E * d.I0) * (1 / 3 + 1e-3 / 4 + 1e-6 / 5 + 1e-9 / 6)
        @test isapprox(δ0, serie_c; rtol = 3 / 1e-6 * eps() * 10)       # cancelación ≈ 3/c²
        @test sub.rango_1_punto == 2 && sub.rango_3_puntos == 3
        for x in comprobar_b27(; DATOS_B27..., fE = 1.01)[1]
            @test x.cumple == (x.categoria != VI)
        end
        @test_throws ArgumentError resolver_voladizo_variable(; L = 1.0, E = 1.0, A = 1.0, I = 1.0, P = 1.0, n_el = 2, variante = :otra)
    end
end
