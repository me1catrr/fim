# Benchmarks básicos de N2 (planificacion/benchmarks.md): B-01, B-03, B-04,
# B-06 y B-08. Cada uno contrasta FIM.jl con una referencia analítica
# independiente (analiticas/benchmarks_basicos.jl), con la tolerancia
# rtol_resolucion(κ) y atol escalada a la magnitud característica.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

sin_fallos(c) = [x.nombre for x in c if !x.cumple]

@testset "Benchmarks básicos (N2a)" begin

    @testset "Las analíticas son independientes del motor" begin
        for f in readdir(joinpath(pkgdir(FIM), "analiticas"); join = true)
            endswith(f, ".jl") || continue
            codigo = join((first(split(l, '#')) for l in split(read(f, String), '\n')), '\n')
            @test !occursin(r"\b(using|import)\b[^\n]*\bFIM\b", codigo)
            @test !occursin("include(", codigo)
            for n in names(FIM)
                n === :FIM && continue
                @test !occursin(Regex("\\b" * string(n) * "\\b"), codigo)
            end
        end
    end

    @testset "B-01 · tensor [[a, b, 0], [b, a, 0], [0, 0, c]]" begin
        # Procedencia: testset de la propuesta F01 (me1catrr/fim, rama
        # claude/f01-elasticidad-ac27e8, commit 27e208b,
        # code/julia/propuestas/f01/test/runtests.jl), con las funciones de
        # FIM. Principales a + b, a − b y c; I1 = 2a + c,
        # I2 = a² − b² + 2ac, I3 = (a² − b²) c.
        # Tolerancias: eigen de una 3×3 con autovalores separados, error
        # ≲ 10·eps·|σ|máx ≈ 2·10⁻⁷ Pa con |σ| ≈ 10⁸ Pa (atol = 1e-6 Pa); la
        # cúbica, √eps cerca de raíces dobles (rtol = 1e-8); direcciones
        # unitarias, 1e-12 (≈ 4500·eps, separación de autovalores O(1)).
        MPa = 1e6
        a, b, c = 50MPa, 30MPa, -20MPa
        σ = [a b 0; b a 0; 0 0 c]
        @test concuerda(principales(σ).valores, [a + b, a - b, c]; atol = 1e-6, rtol = 0.0)
        @test concuerda(principales_cubica(σ), [a + b, a - b, c]; atol = 0.0, rtol = 1e-8)
        I1, I2, I3 = invariantes(σ)
        @test concuerda([I1, I2, I3], [2a + c, a^2 - b^2 + 2a * c, (a^2 - b^2) * c];
                        atol = 0.0, rtol = 1e3eps())
        v = principales(σ).vectores
        @test abs(abs(dot(v[:, 1], [1, 1, 0] / sqrt(2))) - 1) <= 1e-12
        @test abs(abs(dot(v[:, 2], [1, -1, 0] / sqrt(2))) - 1) <= 1e-12
        @test abs(abs(v[3, 3]) - 1) <= 1e-12
    end

    @testset "B-03 · muelles en serie" begin
        s = resolver_b03(; DATOS_B03...)
        @test sin_fallos(comprobar_b03(s, AnaliticaBasicos.b03(; DATOS_B03...); DATOS_B03...)) == String[]
        @test rigidez_muelle(2.0) == [2.0 -2.0; -2.0 2.0]
        @test fuerza_muelle(2.0, [1.0, 1.5]) == 1.0
        @test_throws ArgumentError rigidez_muelle(0.0)
        @test_throws DimensionMismatch fuerza_muelle(1.0, [1.0])
    end

    @testset "B-04 · barra empotrada–libre con carga axial" begin
        s = resolver_b04(; DATOS_B04...)
        @test sin_fallos(comprobar_b04(s, AnaliticaBasicos.b04(; DATOS_B04...); DATOS_B04...)) == String[]
        # Sin impedir el movimiento vertical del extremo, u_Y del nudo 2 no
        # tiene rigidez: resolver lo detecta y lo nombra.
        e = try resolver(s.K, s.f, s.prescritos[1:2]; gdl = s.gdl, coord = s.coord) catch e; e end
        @test e isa MecanismoError && occursin("(nudo 2, u_Y)", sprint(showerror, e))
    end

    @testset "B-06 · celosía simétrica de dos barras" begin
        s = resolver_b06(; DATOS_B06...)
        @test sin_fallos(comprobar_b06(s, AnaliticaBasicos.b06(; DATOS_B06...); DATOS_B06...)) == String[]
        # Otro ángulo y la carga invertida (tracción).
        d = merge(DATOS_B06, (theta = 1.1, P = -3.0e3))
        s2 = resolver_b06(; d...)
        c2 = comprobar_b06(s2, AnaliticaBasicos.b06(; d...); d...)
        @test sin_fallos(filter(x -> x.categoria != "signos", c2)) == String[]
        @test all(>(0), s2.N)                                  # con la carga hacia arriba, tracción
    end

    @testset "B-08 · voladizo con carga puntual" begin
        # Hermite es exacto para el voladizo con carga en el extremo: los
        # valores nodales coinciden con la analítica para cualquier n.
        for n in (1, 4, 7)
            d = merge(DATOS_B08, (n = n,))
            s = resolver_b08(; d...)
            a = AnaliticaBasicos.b08(; L = d.L, E = d.E, I = d.I, P = d.P, x = s.x)
            @test sin_fallos(comprobar_b08(s, a; L = d.L, E = d.E, I = d.I, P = d.P)) == String[]
        end
    end
end
