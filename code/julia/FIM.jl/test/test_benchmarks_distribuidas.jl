# Cargas distribuidas (N2b): cargas nodales equivalentes, esfuerzos con
# carga en el vano y benchmarks B-05, B-09, B-10, B-11 y B-12 frente a las
# analíticas independientes (analiticas/benchmarks_distribuidas.jl).
# Requiere test_benchmarks_basicos.jl (incluye ejemplos/benchmarks_basicos.jl).

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_distribuidas.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_distribuidas.jl"))

# (id, resolver, comprobar, analítica, datos, hiperestática)
const CASOS_VIGA = (
    ("B-09", resolver_b09, comprobar_b09, AnaliticaDistribuidas.b09, DATOS_B09, false),
    ("B-10", resolver_b10, comprobar_b10, AnaliticaDistribuidas.b10, DATOS_B10, false),
    ("B-11", resolver_b11, comprobar_b11, AnaliticaDistribuidas.b11, DATOS_B11, true),
    ("B-12", resolver_b12, comprobar_b12, AnaliticaDistribuidas.b12, DATOS_B12, true),
)
casos_b05(d) = (resolver_b05(; d...), s -> AnaliticaDistribuidas.b05(; L = d.L, E = d.E, A = d.A, q = d.q, x = s.x))

@testset "Cargas distribuidas (N2b)" begin

    @testset "Cargas nodales equivalentes" begin
        L, q = 2.5, -3.0e3
        # Viga horizontal: resultante qL repartida a partes iguales y momentos
        # ±qL²/12 (reacciones de empotramiento perfecto cambiadas de signo).
        fe = cargas_nodales_equivalentes_viga2d([0.0, L], [0.0, 0.0]; qy = q)
        @test concuerda(fe, [0, q * L / 2, q * L^2 / 12, 0, q * L / 2, -q * L^2 / 12];
                        atol = 100eps() * abs(q) * L^2, rtol = 100eps())
        # Elemento inclinado: la carga local (qx, qy) se proyecta a globales;
        # la resultante es (qx x̄ + qy ȳ)·L y el par total es nulo respecto del centro.
        β = 0.6
        ex, ey = [1.0, 1.0 + L * cos(β)], [0.5, 0.5 + L * sin(β)]
        qx, qy = 1.5e3, -4.0e3
        fe = cargas_nodales_equivalentes_viga2d(ex, ey; qx, qy)
        xb, yb = [cos(β), sin(β)], [-sin(β), cos(β)]
        resultante = (qx .* xb .+ qy .* yb) .* L
        @test concuerda(fe[[1, 2]] + fe[[4, 5]], resultante; atol = 100eps() * 5e3 * L, rtol = 100eps())
        @test abs(fe[3] + fe[6]) <= 100eps() * abs(qy) * L^2
        # Barra: (qx L/2) en cada nudo según x̄.
        fb = cargas_nodales_equivalentes_barra2d(ex, ey; qx = qx)
        @test concuerda(fb, [qx * L / 2 .* xb; qx * L / 2 .* xb]; atol = 100eps() * abs(qx) * L, rtol = 100eps())
        @test_throws ArgumentError cargas_nodales_equivalentes_viga2d([0.0, 1.0], [0.0, 0.0]; qy = NaN)
    end

    @testset "Esfuerzos con carga en el vano" begin
        # Biempotrada sin desplazamientos nodales: solo la solución particular.
        E, A, I, L, q = 210e9, 2e-3, 4e-6, 2.0, -1.0e4
        s = esfuerzos_viga2d([0.0, L], [0.0, 0.0], zeros(6); E, A, I, qy = q, qx = 2q, n = 5)
        tol = 100eps() * abs(q) * L^2
        @test concuerda(s.M[[1, 5]], fill(-abs(q) * L^2 / 12, 2); atol = tol, rtol = 0.0)    # extremos
        @test concuerda(s.M[3], abs(q) * L^2 / 24; atol = tol, rtol = 0.0)                   # centro
        @test concuerda(s.V, q .* (L / 2 .- s.x); atol = 100eps() * abs(q) * L, rtol = 0.0)
        @test concuerda(diff(s.V) ./ diff(s.x), fill(-q, 4); atol = 1e3eps() * abs(q), rtol = 0.0)   # dV/dx̄ = −q
        @test concuerda(diff(s.M) ./ diff(s.x), -(s.V[1:4] .+ s.V[2:5]) ./ 2; atol = 1e3eps() * abs(q) * L, rtol = 0.0)
        @test concuerda(s.N, 2q .* (L / 2 .- s.x); atol = 100eps() * abs(q) * L, rtol = 0.0)  # dN/dx̄ = −qx
        # Sin carga, el cálculo es bit a bit el de antes (no se suma nada).
        ue = [1e-4, -2e-4, 3e-4, -1e-4, 5e-4, -2e-4]
        @test esfuerzos_viga2d([0.0, L], [0.0, 1.0], ue; E, A, I, n = 3) ==
              esfuerzos_viga2d([0.0, L], [0.0, 1.0], ue; E, A, I, n = 3, qx = 0.0, qy = 0.0)
        # Barra: sin n con carga, error razonado; con n, N lineal.
        @test_throws ArgumentError esfuerzos_barra2d([0.0, L], [0.0, 0.0], zeros(4); E, A, qx = 1.0)
        sb = esfuerzos_barra2d([0.0, L], [0.0, 0.0], zeros(4); E, A, qx = 3.0, n = 3)
        @test concuerda(sb.N, 3.0 .* (L / 2 .- sb.x); atol = 100eps() * 3L, rtol = 0.0)
    end

    @testset "B-05 · barra con carga axial uniforme" begin
        for n in (1, 2, 4, 7)            # desplazamientos nodales exactos para cualquier n
            d = merge(DATOS_B05, (n = n,))
            s, a = casos_b05(d)
            c = comprobar_b05(s, a(s); d...)
            @test sin_fallos(c) == String[]
            @test nombres(c, VI) == ["desplazamientos nodales frente a q(Lx − x²/2)/(EA)"]
        end
    end

    @testset "B-09 a B-12 · vigas con carga uniforme" begin
        for (id, res, comp, f, d, hiper) in CASOS_VIGA, n in (1, 2, 4)
            id == "B-12" && n == 1 && continue           # (n = 1 es válido; se omite por brevedad)
            dn = merge(d, (n = n,))
            s = res(; dn...)
            c = comp(s, referencia_viga(f, s; dn...); dn...)
            @test sin_fallos(c) == String[]
            vi = nombres(c, VI)
            # Isostáticas: solo desplazamientos. Hiperestáticas: además reacciones y esfuerzos.
            @test any(contains("flechas"), vi) && any(contains("giros"), vi)
            @test any(contains("reacción"), vi) == hiper
            @test any(contains("M en extremos"), vi) == hiper
        end
    end

    @testset "Metatest: E perturbado solo en el primer elemento del motor" begin
        # Fallan todas las comprobaciones de verificación independiente; la
        # consistencia interna, el contorno, los signos y la rigidez se siguen
        # cumpliendo. (La cota energética no es invariante y queda fuera.)
        function revisar(c)
            for x in c
                x.categoria == CE && continue
                if x.categoria in (VI, VR)
                    @test !x.cumple
                else
                    @test x.cumple
                end
            end
        end
        d = DATOS_B05
        s, a = casos_b05(d)
        revisar(comprobar_b05(resolver_b05(; d..., fE1 = 2.0), a(s); d...))
        for (id, res, comp, f, dv, hiper) in CASOS_VIGA
            sp = res(; dv..., fE1 = 2.0)
            revisar(comp(sp, referencia_viga(f, sp; dv...); dv...))
        end
        # En una hiperestática, un E uniforme NO cambia las reacciones (solo
        # cuenta el reparto de rigideces): por eso se perturba un elemento.
        s1 = resolver_b11(; DATOS_B11...)
        s2 = resolver_b11(; merge(DATOS_B11, (E = 2DATOS_B11.E,))...)
        @test isapprox(s1.r[s1.prescritos], s2.r[s2.prescritos]; rtol = 1e-12)
    end
end
