# N2c: B-14 (pórtico), B-21 (sistemas de ADR-012), B-22 y B-23 (brazo
# inclinado en el plano y–z, conectividad directa e invertida).
# Requiere test_benchmarks_basicos.jl y test_benchmarks_distribuidas.jl.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_porticos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_porticos.jl"))

ref_b14(d) = AnaliticaPorticos.b14(; h = d.h, b = d.b, E = d.E, Ic = d.Ic, Ib = d.Ib, H = d.H)
ref_b22(d, s) = AnaliticaPorticos.b22(; L = d.L, alpha = d.alpha, E = d.E, A = d.A, I = d.I, P = d.P,
                                      s = [d.L / 2, d.L], x = s.s)

# En el metatest, toda VI y VR debe fallar y ninguna otra.
function revisar_metatest(c)
    for x in c
        if x.categoria in (VI, VR)
            @test !x.cumple
        else
            @test x.cumple
        end
    end
end

@testset "Pórticos y sistemas de ADR-012 (N2c)" begin

    @testset "B-21 · transformación global físico ↔ computacional 2D" begin
        A = AnaliticaPorticos
        e_x, e_X, e_Y = A.base_2d()
        # Sistema 2D dextrógiro con normal +x: e_X × e_Y = e_x (exacto).
        @test A.producto_vectorial(e_X, e_Y) == e_x
        # La gravedad (0, −g, 0) es (0, −g) en 2D.
        g = 9.81
        @test A.proyectar_2d([0.0, -g, 0.0]) == (0.0, -g)
        puntos = [(0.0, 1.3, -0.7), (0.0, -2.1, 0.4), (0.0, 0.25, 3.0)]
        for p in puntos
            # coordenadas_2d coincide con la proyección sobre e_X, e_Y (exacto:
            # productos por 0 y ±1).
            @test coordenadas_2d(p[2], p[3]) == A.proyectar_2d(collect(p))
            @test coordenadas_fisicas(coordenadas_2d(p[2], p[3])...) == (p[2], p[3])
            # Girar θ alrededor de +x = girar θ antihorario en el plano 2D.
            for θ in (0.3, -1.2, 2.5, π / 2)
                @test all(isapprox.(A.proyectar_2d(A.girar_x(collect(p), θ)),
                                    A.girar_2d(coordenadas_2d(p[2], p[3]), θ); atol = 10eps() * 4, rtol = 0))
            end
            # Ida y vuelta de desplazamientos y giros (exacta).
            @test desplazamientos_fisicos(desplazamientos_2d(p[2], p[3], 0.01)...) == (p[2], p[3], 0.01)
            @test desplazamientos_2d(1e-3, 2e-3, 3e-3) == (-2e-3, 1e-3, 3e-3)      # u_X = −u_z, u_Y = u_y, φ = θ_x
        end
        # Metatest: con la transformación mal definida (X₂D = +z) el sistema 2D
        # no es dextrógiro y la proyección no coincide.
        mal(y, z) = (Float64(z), Float64(y))
        @test A.producto_vectorial([0.0, 0.0, 1.0], e_Y) != e_x
        @test mal(1.3, -0.7) != A.proyectar_2d([0.0, 1.3, -0.7])
    end

    @testset "B-14 · pórtico con dintel flexible y límite de dintel rígido" begin
        d = DATOS_B14
        s = resolver_b14(; d...)
        c = comprobar_b14(s, ref_b14(d); d...)
        @test sin_fallos(c) == String[]
        @test length(nombres(c, VI)) == 6
        # Límite I_dintel → ∞: la rigidez lateral tiende a 24EIc/h³ con
        # 1 − K/K∞ = 3/(6k + 4) (analítica, exacta para cada k).
        for f in (1e2, 1e4)
            dl = merge(d, (Ib = d.Ib * f,))
            sl = resolver_b14(; dl...)
            a = ref_b14(dl)
            @test sin_fallos(comprobar_b14(sl, a; dl...)) == String[]
            Kfe = dl.H / sl.u[sl.gdl[2, 1]]
            @test isapprox(Kfe / a.K_limite, a.relacion_limite; rtol = 10rtol_resolucion(sl.diagnostico.condicion))
            # 1 − K/K∞ tiene cancelación: su error relativo es ≈ eps/(1 − K/K∞).
            @test isapprox(1 - a.relacion_limite, 3 / (6a.k + 4); rtol = 100eps() / (1 - a.relacion_limite))
        end
        # Límite contrario (Ib → 0): dos voladizos, K → 6EIc/h³.
        a0 = ref_b14(merge(d, (Ib = 1e-12 * d.Ib,)))
        @test isapprox(a0.K / (6d.E * d.Ic / d.h^3), 1; rtol = 1e-10)
    end

    @testset "B-14 · metatests (Ib o E de los pilares solo en el motor)" begin
        d = DATOS_B14
        a = ref_b14(d)
        revisar_metatest(comprobar_b14(resolver_b14(; d..., fIb = 2.0), a; d...))
        revisar_metatest(comprobar_b14(resolver_b14(; d..., fEc = 2.0), a; d...))
        # Un E uniforme no cambia los momentos (homogéneos de grado 0 en E).
        s1 = resolver_b14(; d...); s2 = resolver_b14(; merge(d, (E = 2d.E,))...)
        @test isapprox([e.M[1] for e in s1.esf], [e.M[1] for e in s2.esf]; rtol = 1e-12)
    end

    @testset "B-22 · brazo inclinado en el plano y–z" begin
        d = DATOS_B22
        s = resolver_b22(; d...)
        a = ref_b22(d, s)
        c = comprobar_b22(s, a; d...)
        @test sin_fallos(c) == String[]
        @test length(nombres(c, VI)) == 5
        # Cifras de la verificación de ADR-012 §4 (redondeadas a la última cifra escrita).
        @test abs(s.esf[1].M[1] - (-4567.8)) <= 0.05
        @test abs(-s.ul[end, 2] - 2.487e-3) <= 0.5e-6
        # Vuelta a físicos: u_z = −u_X y u_y = u_Y en la punta.
        @test s.fis[end][1] == s.u[s.gdl[end, 2]] && s.fis[end][2] == -s.u[s.gdl[end, 1]]
    end

    @testset "B-22 · metatests" begin
        d = DATOS_B22
        s0 = resolver_b22(; d...)
        a = ref_b22(d, s0)
        revisar_metatest(comprobar_b22(resolver_b22(; d..., fE1 = 2.0), a; d...))
        # Transformación a físicos mutada (z = +X₂D): falla u_z y nada más.
        c = comprobar_b22(resolver_b22(; d..., mutacion = :mapeo_z), a; d...)
        @test [x.nombre for x in c if !x.cumple] == ["desplazamientos físicos u_z de los nudos (B-21)"]
    end

    @testset "B-23 · conectividad invertida (ADR-012 §4)" begin
        d = DATOS_B22
        sd = resolver_b22(; d...)
        si = resolver_b22(; d..., invertir = true)
        a = ref_b22(d, sd)
        @test sin_fallos(comprobar_b22(si, a; d...)) == String[]
        tol = 1e3 * rtol_resolucion(sd.diagnostico.condicion)
        # Mismos desplazamientos (no dependen del sentido de los elementos).
        @test isapprox(si.u, sd.u; rtol = tol, atol = tol * maximum(abs, sd.u))
        for e in eachindex(sd.esf)
            Md, Mi = sd.esf[e].M, si.esf[e].M
            esc = maximum(abs, Md) + d.P * d.L
            @test isapprox(si.esf[e].N, sd.esf[e].N; atol = tol * d.P)             # N se conserva
            @test isapprox(si.esf[e].V, sd.esf[e].V; atol = tol * d.P)             # V se conserva
            @test isapprox(Mi, -reverse(Md); atol = tol * esc)                     # M cambia de signo
            # Fibra traccionada en globales: la misma (−signo(M)·ȳ, con ȳ invertido).
            yb = [-sin(d.alpha), cos(d.alpha)]
            abs(Md[1]) > tol * esc && @test -sign(Md[1]) .* yb == -sign(Mi[2]) .* (-yb)
        end
    end
end
