# =============================================================================
# Tests de F00 (científicos, separados de los de infraestructura).
#
#   julia code/julia/f00/test/runtests.jl
#
# Cubren primer_ejercicio.jl, diagnostico.jl y generar_f00.jl (el JSON de
# referencia del capítulo debe ser reproducible). Solo stdlib (Test,
# LinearAlgebra), Julia ≥ 1.10.
#
# Tolerancias: los sistemas son 2 × 2, bien condicionados (cond(A) < 10) y con
# muy pocas operaciones, así que el error relativo esperado es de unas pocas
# eps(). Se usa rtol = 1e3·eps() ≈ 2e-13 (holgura de tres órdenes sobre ese
# error) y, para los residuos de equilibrio, atol = 1e3·eps()·|P| (escalada a
# la magnitud de la carga, en N).
# =============================================================================

using Test
using LinearAlgebra

const DIR = normpath(joinpath(@__DIR__, ".."))
include(joinpath(DIR, "generar_f00.jl"))   # incluye primer_ejercicio.jl y diagnostico.jl

const RTOL = 1e3 * eps()

@testset "F00" begin

@testset "primer_ejercicio.jl · nudo de dos barras" begin
    d = datos_primer_ejercicio()
    N = esfuerzos_nudo(d.C, [d.A, d.B], d.fuerza)

    # Solución manual independiente: tirante a α sobre la horizontal.
    #   ΣF_Y: N2 sen α − P = 0  →  N2 = P / sen α  (tracción)
    #   ΣF_X: −N1 − N2 cos α = 0 →  N1 = −P / tan α (compresión)
    α = atan(d.h, d.L)
    @test isapprox(N[2], d.P / sin(α); rtol = RTOL)
    @test isapprox(N[1], -d.P / tan(α); rtol = RTOL)

    # Signos (ADR-010): tirante traccionado, brazo comprimido.
    @test N[2] > 0
    @test N[1] < 0

    # Equilibrio del nudo con la geometría inicial.
    @test norm(residuo_equilibrio(d.C, [d.A, d.B], d.fuerza, N)) ≤ 1e3 * eps() * d.P

    # Linealidad: duplicar la carga duplica los axiles.
    @test isapprox(esfuerzos_nudo(d.C, [d.A, d.B], 2 .* d.fuerza), 2 .* N; rtol = RTOL)

    # Simetría especular respecto al eje X: el tirante por debajo y la carga hacia
    # arriba dan los mismos axiles.
    Bsim = [d.B[1], -d.B[2]]
    @test isapprox(esfuerzos_nudo(d.C, [d.A, Bsim], -d.fuerza), N; rtol = RTOL)

    # Tensión del tirante.
    @test isapprox(tension_normal(N[2], d.area_tirante), d.P / sin(α) / d.area_tirante; rtol = RTOL)

    # Mecanismo: barras colineales → error razonado, no un resultado absurdo.
    err = try
        esfuerzos_nudo(d.C, [d.A, [2d.L, 0.0]], d.fuerza); nothing
    catch e
        e
    end
    @test err isa ArgumentError
    @test occursin("mecanismo", err.msg)

    # Entradas inválidas.
    @test_throws ArgumentError vector_unitario([1.0, 1.0], [1.0, 1.0])
    @test_throws ArgumentError esfuerzos_nudo(d.C, [d.A], d.fuerza)
end

@testset "diagnostico.jl · problemas de ERM-I y álgebra" begin
    # Ménsula: M(0) = −P L (tracciona la fibra superior, ADR-010).
    @test momento_empotramiento_mensula(1.5, 4.0e3) ≈ -6.0e3
    # Biapoyada con carga centrada: P L / 4 > 0.
    @test momento_maximo_biapoyada(3.0, 8.0e3) ≈ 6.0e3
    # Barra: σ = N/A y ΔL = N L/(E A), con el caso límite E → ∞ ⇒ ΔL → 0.
    @test tension_normal(20e3, 400e-6) ≈ 50e6
    @test alargamiento_barra(20e3, 2.0, 200e9, 400e-6) ≈ 0.5e-3
    @test alargamiento_barra(20e3, 2.0, Inf, 400e-6) == 0.0
    # Flexión: σmax = 6 M / (b h²), comprobado con el módulo resistente.
    @test isapprox(tension_maxima_rectangular(2.0e3, 0.05, 0.10), 6 * 2.0e3 / (0.05 * 0.10^2); rtol = RTOL)
    @test tension_maxima_rectangular(-2.0e3, 0.05, 0.10) == tension_maxima_rectangular(2.0e3, 0.05, 0.10)
    # Muelles en serie: u2 = F (1/k1 + 1/k2), u1 = F/k1 (flexibilidades en serie).
    u = muelles_en_serie(2.0e6, 1.0e6, 3.0e3)
    @test isapprox(u[1], 3.0e3 / 2.0e6; rtol = RTOL)
    @test isapprox(u[2], 3.0e3 * (1 / 2.0e6 + 1 / 1.0e6); rtol = RTOL)
    # Mohr: invariantes σ1 + σ2 = σx + σy y σ1 σ2 = σx σy − τ².
    m = tensiones_principales_planas(80e6, 20e6, 40e6)
    @test isapprox(m.σ1 + m.σ2, 100e6; rtol = RTOL)
    @test isapprox(m.σ1 * m.σ2, 80e6 * 20e6 - 40e6^2; atol = 1e3 * eps() * 80e6^2)
    @test m.σ1 ≥ m.σ2
end

@testset "generar_f00.jl · JSON reproducible" begin
    ref = referencia_f00()
    @test first.(ref) == ["metadatos", "diagnostico", "recuperacion", "primer_ejercicio"]
    # El JSON versionado coincide byte a byte con el que se genera ahora.
    @test isfile(SALIDA)
    @test read(SALIDA, String) == texto_referencia()
    # El generador es determinista.
    @test texto_referencia() == texto_referencia()
    # Los valores publicados coinciden con las soluciones manuales.
    pe = Dict(ref[4].second)
    @test isapprox(pe["N2_kN"], 10.0 / sin(atan(1.5, 2.0)); rtol = 1e-11)
    @test isapprox(pe["N1_kN"], -10.0 / tan(atan(1.5, 2.0)); rtol = 1e-11)
end

end
