# Matrices elementales, transformación y numeración (tests científicos).
#
# Tolerancias: las matrices se comparan con atol = 100·eps·escala, donde la
# escala es el mayor coeficiente de la matriz (EA/L, 12EI/L³…). Son
# productos de unas pocas operaciones (≤ 10 por coeficiente), así que el
# error de redondeo es ≤ 10·eps·escala; ×10 de margen.

using LinearAlgebra

# Movimientos de sólido rígido del plano para nodos (X, Y) con gdl
# (u_X, u_Y[, φ]): traslación X, traslación Y y giro infinitesimal ω = 1
# alrededor del origen (u_X = −Y, u_Y = X, φ = 1).
function modos_rigidos(coord, con_giro::Bool)
    filas = Vector{Float64}[]
    for modo in 1:3
        v = Float64[]
        for n in axes(coord, 1)
            X, Y = coord[n, 1], coord[n, 2]
            ux, uy, φ = modo == 1 ? (1.0, 0.0, 0.0) : modo == 2 ? (0.0, 1.0, 0.0) : (-Y, X, 1.0)
            append!(v, con_giro ? [ux, uy, φ] : [ux, uy])
        end
        push!(filas, v)
    end
    return reduce(hcat, filas)
end

# Rango numérico con umbral relativo (las matrices son de una sola escala
# física por bloque; se escala por la diagonal para mezclar N/m y N·m/rad).
function rango_escalado(K)
    s = 1 ./ sqrt.(diag(K))
    λ = eigvals(Symmetric(s .* K .* s'))
    return count(>(100 * size(K, 1) * eps() * maximum(λ)), λ), λ
end

@testset "Elementos 2D" begin
    E, A, I = 210e9, 2e-3, 4e-6

    @testset "Geometría y transformación" begin
        L, c, s = geometria_barra2d([1.0, 4.0], [2.0, 6.0])
        @test L == 5.0 && c == 0.6 && s == 0.8
        @test_throws ArgumentError geometria_barra2d([1.0, 1.0], [2.0, 2.0])
        @test_throws ArgumentError geometria_barra2d([0.0, NaN], [0.0, 1.0])
        @test_throws DimensionMismatch geometria_barra2d([0.0, 1.0, 2.0], [0.0, 1.0])
        for β in (0.0, 0.3, π / 2, 2.0, -2.5, π)
            ex, ey = [0.5, 0.5 + 3cos(β)], [-1.0, -1.0 + 3sin(β)]
            T4 = transformacion_barra2d(ex, ey)
            T6 = transformacion_viga2d(ex, ey)
            @test T4' * T4 ≈ LinearAlgebra.I(4) atol = 10eps()          # ortogonal
            @test T6' * T6 ≈ LinearAlgebra.I(6) atol = 10eps()
            @test det(T6) ≈ 1 atol = 10eps()              # sin reflexión: conserva φ
            # x̄ es el vector unitario de i a j: ū_i de u = e_x̄ vale 1.
            e = [cos(β), sin(β)]
            @test (T4 * [e; e])[[1, 3]] ≈ [1, 1] atol = 10eps()
            @test (T4 * [e; e])[[2, 4]] ≈ [0, 0] atol = 10eps()
            # ȳ = x̄ girado +90°.
            ey_loc = [-sin(β), cos(β)]
            @test (T4 * [ey_loc; ey_loc])[[2, 4]] ≈ [1, 1] atol = 10eps()
        end
    end

    @testset "Barra: valores, simetría, rango 1 y modos rígidos" begin
        # Barra horizontal: K = EA/L en (u_Xi, u_Xj).
        Ke = rigidez_barra2d([0.0, 2.0], [0.0, 0.0]; E, A)
        k = E * A / 2
        @test Ke ≈ k * [1 0 -1 0; 0 0 0 0; -1 0 1 0; 0 0 0 0] atol = 100eps() * k
        # Barra inclinada (3-4-5): coeficientes c², cs, s² conocidos.
        Ke = rigidez_barra2d([0.0, 3.0], [0.0, 4.0]; E, A)
        k = E * A / 5
        B = [0.36 0.48; 0.48 0.64]
        @test Ke ≈ k * [B -B; -B B] atol = 100eps() * k
        @test Ke == Ke'                                    # simétrica bit a bit
        λ = eigvals(Symmetric(Ke))
        @test minimum(λ) >= -100eps() * k                  # semidefinida
        @test count(>(100eps() * k), λ) == 1               # rango 1
        R = modos_rigidos([0.0 0.0; 3.0 4.0], false)
        @test norm(Ke * R) <= 100eps() * k * norm(R)       # núcleo = modos rígidos
        @test_throws ArgumentError rigidez_barra2d([0.0, 1.0], [0.0, 0.0]; E = -E, A)
        @test_throws ArgumentError rigidez_barra2d([0.0, 1.0], [0.0, 0.0]; E, A = 0.0)
    end

    @testset "Viga-pórtico: valores, simetría, rango 3 y modos rígidos" begin
        L = 2.0
        Kl = rigidez_local_viga2d(E, A, I, L)
        # Coeficientes de Euler–Bernoulli escritos aparte.
        @test Kl[1, 1] == E * A / L && Kl[1, 4] == -E * A / L
        # Cada coeficiente tiene sus unidades (N/m, N, N·m/rad): la escala del
        # atol es el propio coeficiente (≤ 5 operaciones, redondeo ≤ 5·eps).
        for (k, ref) in ((Kl[2, 2], 12E * I / L^3), (Kl[2, 3], 6E * I / L^2),
                         (Kl[3, 3], 4E * I / L), (Kl[3, 6], 2E * I / L))
            @test isapprox(k, ref; atol = 100eps() * abs(ref), rtol = 0)
        end
        @test Kl == Kl'
        # Horizontal de i a j: global = local.
        @test rigidez_viga2d([0.0, L], [0.0, 0.0]; E, A, I) ≈ Kl atol = 100eps() * maximum(abs, Kl)
        for (ex, ey) in (([0.0, L], [0.0, 0.0]), ([1.0, 1.0 + 1.2], [0.5, 0.5 + 1.6]),
                         ([0.0, -1.0], [0.0, 3.0]))
            Ke = rigidez_viga2d(ex, ey; E, A, I)
            @test Ke == Ke'
            r, λ = rango_escalado(Ke)
            @test r == 3                                    # 6 gdl − 3 modos rígidos
            @test minimum(λ) >= -100 * 6 * eps() * maximum(λ)
            R = modos_rigidos([ex ey], true)
            # Escala de K·R: |K|·|R| (mezcla N/m·m y N·m/rad·rad).
            @test all(abs.(Ke * R) .<= 100eps() .* (abs.(Ke) * abs.(R)))
        end
    end

    @testset "Invariancia ante rotación (B-16, parcial)" begin
        # Ke = Tᵀ K̄ T con T ortogonal es una semejanza: mismo espectro que K̄.
        # La matriz mezcla unidades (N/m, N, N·m/rad), así que se compara con
        # una cota absoluta respecto de su mayor autovalor (Weyl): el error de
        # redondeo de Ke y de eigvals es ≲ c·n·eps·‖K‖₂ por autovalor, con
        # c ≈ 10 para el producto Tᵀ K̄ T y el algoritmo simétrico; ×10 de
        # margen: atol = 100·n·eps·λ_max, sin tolerancia relativa.
        L = 2.5
        λ0 = sort(eigvals(Symmetric(rigidez_local_viga2d(E, A, I, L))))
        tol = 100 * 6 * eps() * maximum(λ0)
        for β in (0.4, 1.9, -2.2)
            Ke = rigidez_viga2d([0.0, L * cos(β)], [0.0, L * sin(β)]; E, A, I)
            @test concuerda(sort(eigvals(Symmetric(Ke))), λ0; atol = tol, rtol = 0.0)
        end
    end

    @testset "Numeración, topología y ensamblaje" begin
        gdl = numerar_gdl(3, 3)
        @test gdl == [1 2 3; 4 5 6; 7 8 9]
        @test gdl_elemento(gdl, (1, 2)) == [1, 2, 3, 4, 5, 6]
        @test gdl_elemento(gdl, (3, 2); componentes = 1:2) == [7, 8, 4, 5]
        @test coordenadas_elemento([0.0 0.0; 2.0 0.0; 0.0 1.0], (3, 2)) == ([0.0, 2.0], [1.0, 0.0])
        @test_throws ArgumentError numerar_gdl(0, 3)

        K = zeros(4, 4); f = zeros(4)
        ensamblar!(K, f, [1, 3], [1.0 -1.0; -1.0 1.0], [0.5, 0.25])
        ensamblar!(K, [3, 4], [2.0 -2.0; -2.0 2.0])
        @test K == [1 0 -1 0; 0 0 0 0; -1 0 3 -2; 0 0 -2 2]
        @test f == [0.5, 0, 0.25, 0]
        @test_throws DimensionMismatch ensamblar!(K, [1, 2, 3], ones(2, 2))
        @test_throws ArgumentError ensamblar!(K, [1, 1], ones(2, 2))
        @test_throws BoundsError ensamblar!(K, [1, 5], ones(2, 2))

        u = collect(1.0:9.0)
        @test extraer_desplazamientos([7, 8, 4, 5], u) == [7.0, 8.0, 4.0, 5.0]
        @test extraer_desplazamientos([1 2 3; 4 5 6], u) == [1.0 2.0 3.0; 4.0 5.0 6.0]
    end
end
