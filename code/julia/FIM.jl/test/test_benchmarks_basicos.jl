# Benchmarks básicos de N2 (planificacion/benchmarks.md): B-01, B-03, B-04,
# B-06 y B-08. Cada uno contrasta FIM.jl con una referencia analítica
# independiente (analiticas/benchmarks_basicos.jl), con la tolerancia
# rtol_resolucion(κ) y atol escalada a la magnitud característica.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "benchmarks_basicos.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "benchmarks_basicos.jl"))

sin_fallos(c) = [x.nombre for x in c if !x.cumple]
nombres(c, cat) = [x.nombre for x in c if x.categoria == cat]

# Casos: (nombre, resolver, comprobar, analítica, datos, parámetro de rigidez
# que perturba el metatest).
const CASOS_BASICOS = (
    ("B-03", resolver_b03, comprobar_b03, d -> AnaliticaBasicos.b03(; d...), DATOS_B03, :k1),
    ("B-04", resolver_b04, comprobar_b04, d -> AnaliticaBasicos.b04(; d...), DATOS_B04, :E),
    ("B-06", resolver_b06, comprobar_b06, d -> AnaliticaBasicos.b06(; d...), DATOS_B06, :E),
    ("B-08", resolver_b08, comprobar_b08,
     d -> AnaliticaBasicos.b08(; L = d.L, E = d.E, I = d.I, P = d.P, x = collect(range(0, d.L; length = d.n + 1))),
     DATOS_B08, :E),
)

@testset "Benchmarks básicos (N2a)" begin

    @testset "Las analíticas son independientes del motor" begin
        for f in readdir(joinpath(pkgdir(FIM), "analiticas"); join = true)
            endswith(f, ".jl") || continue
            codigo = join((first(split(l, '#')) for l in split(read(f, String), '\n')), '\n')
            @test !occursin(r"\b(using|import)\b[^\n]*\bFIM\b", codigo)
            @test !occursin(r"\bFIM\.", codigo)               # ni FIM.funcion_interna
            @test !occursin("include(", codigo)
            for n in names(FIM; all = false)
                n === :FIM && continue
                # (?<![\w!]) y (?![\w!]): detecta también los nombres con «!».
                @test !occursin(Regex("(?<![\\w!])" * replace(string(n), "!" => "\\!") * "(?![\\w!])"), codigo)
            end
        end
    end

    @testset "B-01 · tensor [[a, b, 0], [b, a, 0], [0, 0, c]]" begin
        # Procedencia: testset de la propuesta F01 (me1catrr/fim, rama
        # claude/f01-elasticidad-ac27e8, commit 27e208b,
        # code/julia/propuestas/f01/test/runtests.jl), con las funciones de FIM.
        # Principales a + b, a − b y c; I1 = 2a + c, I2 = a² − b² + 2ac,
        # I3 = (a² − b²) c.
        MPa = 1e6
        a, b, c = 50MPa, 30MPa, -20MPa
        σ = [a b 0; b a 0; 0 0 c]
        λ = [a + b, a - b, c]                      # 80, 20 y −20 MPa
        esc = maximum(abs, λ)
        sep = minimum(abs(λ[i] - λ[j]) for i in 1:3 for j in i+1:3)   # 40 MPa
        # eigen (simétrica 3×3): |δλ| ≤ c·n·eps·‖σ‖₂ (Weyl), c ≈ 10 ⇒ ×10 de margen.
        @test concuerda(principales(σ).valores, λ; atol = 100 * 3 * eps() * esc, rtol = 0.0)
        # Cúbica trigonométrica: el argumento del arccos, arg = (3√3/2) J3/J2^{3/2},
        # tiene un error ≲ 25·eps·|arg|; el arccos lo amplifica por
        # 1/√(1 − arg²), que crece cuando dos raíces se acercan, y el radio
        # r = 2√(J2/3) lo pasa a tensiones. Cota ×10.
        _, _, J2, J3 = esferico_desviador(σ)
        arg = (3sqrt(3) / 2) * J3 / J2^1.5
        r = 2sqrt(J2 / 3)
        cota_cubica = 10 * (r * 25 * eps() * abs(arg) / (3sqrt(1 - arg^2)) + 10 * eps() * esc)
        @test concuerda(principales_cubica(σ), λ; atol = cota_cubica, rtol = 0.0)
        @test cota_cubica < 1e-12 * esc               # raíces bien separadas: mucho menos que √eps
        # Invariantes: I2 tiene cancelación (factor (a² + b² + 2|ac|)/|I2| = 13,5)
        # e I3 = det (factor (a² + b²)|c|/|I3| ≈ 2,1); rtol = 100·eps × factor.
        I1, I2, I3 = invariantes(σ)
        f2 = (a^2 + b^2 + 2abs(a * c)) / abs(a^2 - b^2 + 2a * c)
        f3 = (a^2 + b^2) * abs(c) / abs((a^2 - b^2) * c)
        @test concuerda(I1, 2a + c; atol = 0.0, rtol = 100eps())
        @test concuerda(I2, a^2 - b^2 + 2a * c; atol = 0.0, rtol = 100eps() * f2)
        @test concuerda(I3, (a^2 - b^2) * c; atol = 0.0, rtol = 100eps() * f3)
        # Direcciones unitarias: error ≲ eps·esc/sep (separación de autovalores),
        # ×1000 de margen.
        v = principales(σ).vectores
        tol_v = 1e3 * eps() * esc / sep
        @test abs(abs(dot(v[:, 1], [1, 1, 0] / sqrt(2))) - 1) <= tol_v
        @test abs(abs(dot(v[:, 2], [1, -1, 0] / sqrt(2))) - 1) <= tol_v
        @test abs(abs(v[3, 3]) - 1) <= tol_v
    end

    @testset "Contrastes y clasificación" begin
        for (id, res, comp, ana, d, _) in CASOS_BASICOS
            s = res(; d...)
            c = comp(s, ana(d); d...)
            @test sin_fallos(c) == String[]
            # En estructuras isostáticas, solo los desplazamientos son
            # verificación independiente; esfuerzos y reacciones, consistencia.
            vi = nombres(c, VI)
            @test !isempty(vi)
            @test all(n -> !occursin("estática", n) && !occursin("reacción", n) && !occursin("N ", n), vi)
            @test all(n -> occursin("(estática)", n) || occursin("Σ", n) || occursin("Clapeyron", n) ||
                           occursin("simetría", n) || occursin("u_X = 0", n) || occursin("momentos", n),
                      nombres(c, CI))
            @test Set(x.categoria for x in c) ⊆ Set([VI, VR, CI, "contorno", "signos", "rigidez"])
            @test "contorno" in Set(x.categoria for x in c) && "rigidez" in Set(x.categoria for x in c)
        end
    end

    @testset "Metatest: perturbar la rigidez solo en el motor" begin
        # Si se duplica E o k solo en el modelo matricial (la referencia
        # analítica conserva el valor correcto), toda comprobación de
        # verificación independiente o redundante debe fallar, y ninguna de
        # consistencia interna, contorno, signos o rigidez. Así se comprueba
        # que las categorías dicen la verdad (R1 de la revisión de N2a).
        for (id, res, comp, ana, d, clave) in CASOS_BASICOS
            dp = merge(d, NamedTuple{(clave,)}((2 * d[clave],)))
            c = comp(res(; dp...), ana(d); d...)
            for x in c
                if x.categoria in (VI, VR)
                    @test !x.cumple
                else
                    @test x.cumple
                end
            end
        end
    end

    @testset "B-03 · muelles: API" begin
        @test rigidez_muelle(2.0) == [2.0 -2.0; -2.0 2.0]
        @test fuerza_muelle(2.0, [1.0, 1.5]) == 1.0
        @test fuerza_muelle(2.0, [1.5, 1.0]) == -1.0        # compresión: N < 0
        @test_throws ArgumentError rigidez_muelle(0.0)
        @test_throws ArgumentError fuerza_muelle(0.0, [1.0, 2.0])
        @test_throws DimensionMismatch fuerza_muelle(1.0, [1.0])
    end

    @testset "B-04 · el extremo sin apoyo vertical no tiene rigidez" begin
        s = resolver_b04(; DATOS_B04...)
        e = try resolver(s.K, s.f, s.prescritos[1:2]; gdl = s.gdl, coord = s.coord) catch e; e end
        @test e isa MecanismoError && occursin("(nudo 2, u_Y)", sprint(showerror, e))
    end

    @testset "B-06 · otro ángulo, tracción y pandeo" begin
        d = merge(DATOS_B06, (theta = 1.1, P = -3.0e2))
        c2 = comprobar_b06(resolver_b06(; d...), AnaliticaBasicos.b06(; d...); d...)
        @test sin_fallos(filter(x -> x.categoria != "signos", c2)) == String[]
        @test all(>(0), resolver_b06(; d...).N)              # con la carga hacia arriba, tracción
        # Hipótesis «sin pandeo» con la sección tubular declarada: |N|/P_cr ≈ 3,7 %.
        a = AnaliticaBasicos.b06(; DATOS_B06...)
        @test 0.03 < a.pandeo.relacion < 0.04
    end

    @testset "B-08 · exacto para cualquier número de elementos" begin
        # Hermite es exacto para el voladizo con carga en el extremo.
        for n in (1, 4, 7)
            d = merge(DATOS_B08, (n = n,))
            s = resolver_b08(; d...)
            a = AnaliticaBasicos.b08(; L = d.L, E = d.E, I = d.I, P = d.P, x = s.x)
            @test sin_fallos(comprobar_b08(s, a; d...)) == String[]
        end
        # La amplificación del redondeo al recuperar M y V crece al acortar
        # los elementos (cancelación): 7 con n = 1, ≈ 511 con n = 4.
        a1 = amplificacion_hermite(resolver_b08(; merge(DATOS_B08, (n = 1,))...); E = DATOS_B08.E, I = DATOS_B08.I)
        a4 = amplificacion_hermite(resolver_b08(; DATOS_B08...); E = DATOS_B08.E, I = DATOS_B08.I)
        @test isapprox(a1, 7; rtol = 1e-10)
        @test 400 < a4 < 600
    end
end
