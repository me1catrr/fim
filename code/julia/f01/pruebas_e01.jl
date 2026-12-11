# =============================================================================
# F01 · Tests independientes de la práctica E01.
#
# Cada test compara con una referencia que NO sale del código que se prueba:
#   - formas cerradas a mano (D₁₁ = E/(1−ν²), D₃₃ = G);
#   - otra vía de cálculo (D = inversa de la flexibilidad; principales con
#     eigvals de LinearAlgebra sobre el tensor 3×3);
#   - casos físicos (tracción uniaxial, cortante puro τ = Gγ);
#   - casos límite y datos no válidos (ν = 1/2, E ≤ 0);
#   - los valores publicados en data/referencia/f01.json, generados con FIM.jl.
#
# Tolerancias: RTOL = 1e3·eps() ≈ 2e-13 en fórmulas directas de pocas
# operaciones (error esperado de unas pocas eps(), holgura de tres órdenes);
# RTOL_EIG = 1e-10 frente a eigvals (algoritmo iterativo); atol = RTOL·|σ|
# donde la referencia es cero.
#
# Solo biblioteca estándar (Test, LinearAlgebra, Random). Código original de
# FIM (MIT).
# =============================================================================

using Test
using LinearAlgebra
using Random

const RAIZ_FIM = normpath(joinpath(@__DIR__, "..", "..", ".."))
const JSON_F01 = read(joinpath(RAIZ_FIM, "data", "referencia", "f01.json"), String)

function _objeto_json(texto, clave)
    m = match(Regex("\"" * clave * "\": \\{"), texto)
    m === nothing && error("no existe el objeto $clave en f01.json")
    i = m.offset + length(m.match) - 1
    nivel = 0
    k = i
    while k <= lastindex(texto)          # índices UTF-8 válidos (hay tildes)
        c = texto[k]
        nivel += c == '{' ? 1 : c == '}' ? -1 : 0
        nivel == 0 && return texto[i:k]
        k = nextind(texto, k)
    end
    error("objeto $clave sin cerrar")
end
function valor_f01(ruta)
    partes = split(ruta, ".")
    texto = JSON_F01
    for p in partes[1:end-1]
        texto = _objeto_json(texto, p)
    end
    m = match(Regex("\"" * partes[end] * "\": (-?[0-9.eE+-]+)"), texto)
    m === nothing && error("no existe la clave $ruta en f01.json")
    return parse(Float64, m[1])
end

const RTOL = 1e3 * eps()
const RTOL_EIG = 1e-10

"""
    probar_e01()

Ejecuta todos los tests sobre las funciones definidas en el ámbito actual
(las de la solución o las de la plantilla del alumnado).
"""
function probar_e01()
    @testset "F01 · práctica E01" begin
        E, ν = 210e9, 0.3
        G = E / (2 * (1 + ν))

        @testset "matriz D: formas cerradas y otra vía" begin
            D = matriz_D_tension_plana(E, ν)
            @test size(D) == (3, 3)
            @test D ≈ D' rtol = RTOL
            @test isapprox(D[1, 1], E / (1 - ν^2); rtol = RTOL)
            @test isapprox(D[1, 2], ν * E / (1 - ν^2); rtol = RTOL)
            @test isapprox(D[3, 3], G; rtol = RTOL)   # D₃₃ = G solo con γ ingenieril
            S = [1/E -ν/E 0; -ν/E 1/E 0; 0 0 1/G]     # flexibilidad: ε = S σ
            @test isapprox(D * S, I(3); atol = 1e-12)
        end

        @testset "casos físicos" begin
            D = matriz_D_tension_plana(E, ν)
            σ0 = 100e6
            σ = tensiones_plano(D, [σ0 / E, -ν * σ0 / E, 0.0])   # tracción uniaxial
            @test isapprox(σ[1], σ0; rtol = RTOL)
            @test isapprox(σ[2], 0.0; atol = RTOL * σ0)
            γ = 300e-6
            τ = tensiones_plano(D, [0.0, 0.0, γ])[3]              # cortante puro
            @test isapprox(τ, G * γ; rtol = RTOL)                 # detecta el error del factor 2
        end

        @testset "roseta: reconstruye un estado conocido" begin
            εx, εy, γ = 420e-6, -130e-6, 210e-6
            galga(θ) = εx * cosd(θ)^2 + εy * sind(θ)^2 + γ * sind(θ) * cosd(θ)
            r = roseta_a_voigt(galga(0), galga(45), galga(90))
            @test isapprox(r, [εx, εy, γ]; rtol = 1e-12)
        end

        @testset "principales: invariantes y eigvals" begin
            rng = MersenneTwister(2026)
            for _ in 1:20
                σ = (rand(rng, 3) .- 0.5) .* 400e6
                p = principales_tension_plana(σ)
                @test length(p) == 3
                @test issorted(collect(p); rev = true)
                T = [σ[1] σ[3] 0; σ[3] σ[2] 0; 0 0 0]
                @test isapprox(collect(p), sort(eigvals(Symmetric(T)); rev = true);
                               rtol = RTOL_EIG, atol = RTOL_EIG * maximum(abs, σ))
                λ = eigvals(Symmetric(T))                 # radios de los tres círculos de Mohr
                radios = [abs(λ[i] - λ[j]) / 2 for (i, j) in ((1, 2), (1, 3), (2, 3))]
                @test isapprox(tau_max(p), maximum(radios); rtol = RTOL_EIG, atol = RTOL_EIG * maximum(abs, σ))
            end
            # Casos cerrados: biaxial igual (τmax = σ/2, fuera del plano) y cortante puro (τmax = τ).
            @test isapprox(tau_max(principales_tension_plana([150e6, 150e6, 0.0])), 75e6; rtol = RTOL)
            @test isapprox(tau_max(principales_tension_plana([-80e6, -80e6, 0.0])), 40e6; rtol = RTOL)
            @test isapprox(tau_max(principales_tension_plana([0.0, 0.0, 60e6])), 60e6; rtol = RTOL)
        end

        @testset "energía: positiva y coherente con ½σ:ε" begin
            rng = MersenneTwister(11)
            D = matriz_D_tension_plana(E, ν)
            for _ in 1:20
                ε = (rand(rng, 3) .- 0.5) .* 2e-3
                σ = tensiones_plano(D, ε)
                W = densidad_energia_plano(σ, ε)
                @test W > 0
                # Forma cerrada, independiente de D y de σ:
                W_ref = E / (2 * (1 - ν^2)) * (ε[1]^2 + ε[2]^2 + 2ν * ε[1] * ε[2]) + G * ε[3]^2 / 2
                @test isapprox(W, W_ref; rtol = 1e-12)
            end
        end

        @testset "datos no válidos, con mensaje razonado" begin
            mensaje(f) = try f(); "" catch e; e isa ArgumentError ? e.msg : "no es ArgumentError" end
            @test_throws ArgumentError matriz_D_tension_plana(E, 0.5)
            @test_throws ArgumentError matriz_D_tension_plana(-E, 0.3)
            @test_throws ArgumentError matriz_D_tension_plana(0.0, 0.3)
            @test occursin("ν", mensaje(() -> matriz_D_tension_plana(E, 0.5)))
            @test occursin("E", mensaje(() -> matriz_D_tension_plana(-E, 0.3)))
            @test occursin("intercambia", mensaje(() -> matriz_D_tension_plana(0.3, E)))  # argumentos cambiados
        end

        @testset "E01 frente a f01.json (FIM.jl)" begin
            r = calcular_e01()
            @test isapprox(r.ε[3] * 1e6, valor_f01("e01.gamma_xy_me"); rtol = 1e-12)
            @test isapprox(r.εz * 1e6, valor_f01("e01.eps_z_me"); rtol = 1e-12)
            @test isapprox(r.σ[1] / 1e6, valor_f01("e01.sigma_x_MPa"); rtol = 1e-12)
            @test isapprox(r.σ[2] / 1e6, valor_f01("e01.sigma_y_MPa"); rtol = 1e-12)
            @test isapprox(r.σ[3] / 1e6, valor_f01("e01.tau_xy_MPa"); rtol = 1e-12)
            @test isapprox(r.principales[1] / 1e6, valor_f01("e01.s1_MPa"); rtol = 1e-12)
            @test isapprox(r.principales[3] / 1e6, valor_f01("e01.s3_MPa"); rtol = 1e-12)
            @test isapprox(r.τmax / 1e6, valor_f01("e01.tau_max_MPa"); rtol = 1e-12)
            @test isapprox(r.W, valor_f01("e01.W"); rtol = 1e-12)
            @test r.uso < 1   # régimen elástico: Tresca por debajo de fy
        end
    end
end
