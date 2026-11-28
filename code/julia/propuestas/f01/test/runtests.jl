# Pruebas de la propuesta F01 (src/TensionesF01.jl).
#
#   julia --project=code/julia/propuestas/f01 -e 'using Pkg; Pkg.test()'
#
# Cada bloque contrasta la implementación con una referencia INDEPENDIENTE:
# soluciones cerradas a mano, otra vía de cálculo (condensación estática,
# cúbica característica, flexibilidad invertida) o casos límite físicos.
#
# Tolerancias (|a − b| ≤ atol + rtol·|b|):
# - Operaciones algebraicas directas con datos O(1) en unidades propias:
#   rtol = 1e-12 (varias operaciones en coma flotante, eps ≈ 2,2e-16).
# - Módulos en Pa (≈ 1e11): rtol = 1e-12 y atol escalada a 1e-12·E.
# - Valores principales por la cúbica: rtol = 1e-8 (√eps cerca de raíces dobles).
# - Comparación con el redondeo del CTE (G = 81 GPa): rtol = 5e-3, porque la
#   norma da G con dos cifras significativas.

using Test
using LinearAlgebra
using Random
using TensionesF01

const FUENTE = joinpath(@__DIR__, "..", "src", "TensionesF01.jl")   # código mostrado en el libro

cerca(a, b; rtol = 1e-12, atol = 0.0) = all(abs.(a .- b) .<= atol .+ rtol .* abs.(b))

# Acero estructural de la especificación del colector §5 (NOR, CTE DB SE-A tabla 4.1).
const E_ACERO = 210e9      # Pa
const NU_ACERO = 0.3
const MPa = 1e6

@testset "TensionesF01" begin

    @test isfile(FUENTE)

    @testset "Constantes elásticas: Lamé, G y K (forma cerrada)" begin
        λ, μ = constantes_lame(E_ACERO, NU_ACERO)
        # A mano: λ = 210e9·0,3/(1,3·0,4) = 63e9/0,52; μ = 210e9/2,6.
        @test cerca(λ, 63e9 / 0.52)
        @test cerca(μ, 210e9 / 2.6)
        @test cerca(modulo_cortante(E_ACERO, NU_ACERO), μ)
        @test cerca(modulo_volumetrico(E_ACERO, NU_ACERO), 175e9)
        # K = λ + 2μ/3 (identidad independiente)
        @test cerca(modulo_volumetrico(E_ACERO, NU_ACERO), λ + 2μ / 3)
        # Ida y vuelta
        E2, ν2 = modulos_desde_lame(λ, μ)
        @test cerca(E2, E_ACERO)
        @test cerca(ν2, NU_ACERO)
        # El CTE redondea G a 81 GPa: E/(2(1+ν)) = 80,77 GPa (diferencia < 0,5 %).
        @test isapprox(μ, 81e9; rtol = 5e-3)
        @test !isapprox(μ, 81e9; rtol = 1e-3)   # la discrepancia existe y se explica en el texto
    end

    @testset "Datos no válidos: mensajes razonados" begin
        @test_throws ArgumentError constantes_lame(-1.0, 0.3)
        @test_throws ArgumentError constantes_lame(E_ACERO, 0.5)     # incompresible
        @test_throws ArgumentError constantes_lame(E_ACERO, -1.0)
        @test_throws ArgumentError matriz_constitutiva(:tension_plana, E_ACERO, 0.5)
        @test_throws ArgumentError matriz_constitutiva(:viga, E_ACERO, NU_ACERO)
        # ν y E intercambiados: el mensaje lo dice
        err = try
            constantes_lame(0.3, E_ACERO)
        catch e
            e
        end
        @test err isa ArgumentError && occursin("intercambiado", err.msg)
    end

    @testset "matriz_constitutiva: simetría, positividad y casos límite" begin
        for tipo in (:tension_plana, :deformacion_plana, :tridimensional)
            D = matriz_constitutiva(tipo, E_ACERO, NU_ACERO)
            @test D ≈ D' rtol = 1e-14
            @test isposdef(Symmetric(D))
        end
        # ν = 0: sin acoplamiento de Poisson; D = E·diag(1, 1, 1/2) en los dos estados planos.
        for tipo in (:tension_plana, :deformacion_plana)
            @test cerca(matriz_constitutiva(tipo, E_ACERO, 0.0), E_ACERO * Diagonal([1, 1, 0.5]);
                        atol = 1e-12 * E_ACERO)
        end
        # Coeficientes cerrados del acero en tensión plana: E/(1−ν²) = 210e9/0,91.
        Dts = matriz_constitutiva(:tension_plana, E_ACERO, NU_ACERO)
        @test cerca(Dts[1, 1], 210e9 / 0.91)
        @test cerca(Dts[3, 3], modulo_cortante(E_ACERO, NU_ACERO))
    end

    @testset "Estados planos frente a 3D (contraste independiente)" begin
        D3 = matriz_constitutiva(:tridimensional, E_ACERO, NU_ACERO)
        idx = [1, 2, 4]                       # εx, εy, γxy
        # Deformación plana: εz = γxz = γyz = 0 ⇒ submatriz de D3.
        @test cerca(matriz_constitutiva(:deformacion_plana, E_ACERO, NU_ACERO), D3[idx, idx];
                    atol = 1e-12 * E_ACERO)
        # Tensión plana: σz = τxz = τyz = 0 ⇒ inversa de la submatriz (x, y, xy) de la
        # flexibilidad 3D (equivale a condensar εz en la rigidez).
        C3 = inv(D3)                          # aquí la inversa ES el objeto a contrastar
        @test cerca(matriz_constitutiva(:tension_plana, E_ACERO, NU_ACERO), inv(C3[idx, idx]);
                    rtol = 1e-10, atol = 1e-10 * E_ACERO)
        # σz recuperada en deformación plana y εz en tensión plana, contra la ley 3D.
        εp = [4.0e-4, -1.0e-4, 2.0e-4]
        ps = tensor_estado_plano(:tension_plana, εp, E_ACERO, NU_ACERO)
        @test abs(tension_desde_deformacion(ps.eps, E_ACERO, NU_ACERO)[3, 3]) <= 1e-12 * E_ACERO * 1e-3
        @test cerca(tension_desde_deformacion(ps.eps, E_ACERO, NU_ACERO), ps.sigma;
                    atol = 1e-9 * MPa)
        pd = tensor_estado_plano(:deformacion_plana, εp, E_ACERO, NU_ACERO)
        @test cerca(tension_desde_deformacion(pd.eps, E_ACERO, NU_ACERO), pd.sigma;
                    atol = 1e-9 * MPa)
        @test pd.eps[3, 3] == 0
        @test ps.sigma[3, 3] == 0
    end

    @testset "Hooke generalizada: casos físicos y ida y vuelta" begin
        # Tracción uniaxial σ0: εx = σ0/E y εy = εz = −ν σ0/E (Poisson).
        σ0 = 100MPa
        ε = deformacion_desde_tension(Diagonal([σ0, 0, 0]) |> Matrix, E_ACERO, NU_ACERO)
        @test cerca(diag(ε), [σ0 / E_ACERO, -NU_ACERO * σ0 / E_ACERO, -NU_ACERO * σ0 / E_ACERO])
        @test cerca(ε - Diagonal(diag(ε)), zeros(3, 3); atol = 1e-30)
        # Presión hidrostática p: tr ε = −p/K.
        p = 50MPa
        εh = deformacion_desde_tension(-p * Matrix(1.0I, 3, 3), E_ACERO, NU_ACERO)
        @test cerca(deformacion_volumetrica(εh), -p / modulo_volumetrico(E_ACERO, NU_ACERO))
        # Cortante puro: τ = G γ.
        γ = 3e-4
        εc = [0 γ/2 0; γ/2 0 0; 0 0 0]
        @test cerca(tension_desde_deformacion(εc, E_ACERO, NU_ACERO)[1, 2],
                    modulo_cortante(E_ACERO, NU_ACERO) * γ)
        # Ida y vuelta y coherencia con Voigt, con un estado aleatorio de semilla fija.
        rng = MersenneTwister(20261128)
        for _ in 1:20
            A = 1e-3 * (rand(rng, 3, 3) .- 0.5)
            ε = (A + A') / 2
            σ = tension_desde_deformacion(ε, E_ACERO, NU_ACERO)
            @test cerca(deformacion_desde_tension(σ, E_ACERO, NU_ACERO), ε;
                        rtol = 1e-10, atol = 1e-18)
            D3 = matriz_constitutiva(:tridimensional, E_ACERO, NU_ACERO)
            @test cerca(D3 * voigt_deformacion(ε), voigt_tension(σ); rtol = 1e-12, atol = 1e-3)
            # B-02 · Energía: W = ½ σ:ε = ½ σᵥ·εᵥ > 0 (con γ ingenieril).
            W = densidad_energia(σ, ε)
            @test W > 0
            @test cerca(W, dot(voigt_tension(σ), voigt_deformacion(ε)) / 2; rtol = 1e-12)
        end
    end

    @testset "Cinemática: gradiente, deformación y giro" begin
        # Giro infinitesimal de sólido rígido: H antisimétrico ⇒ ε = 0.
        ω = 1e-4
        H = [0 -ω 0; ω 0 0; 0 0 0]
        @test tensor_deformaciones(H) == zeros(3, 3)
        @test tensor_giro(H) == H
        # Descomposición H = ε + ω para un H cualquiera.
        H2 = [4e-4 3e-4 0; -1e-4 -0.5e-4 0; 0 0 0]
        @test tensor_deformaciones(H2) + tensor_giro(H2) ≈ H2
        @test tensor_deformaciones(H2) ≈ tensor_deformaciones(H2)'
        @test tensor_giro(H2) ≈ -tensor_giro(H2)'
        # Fibras: ε_n según los ejes es la diagonal; γ entre x e y es 2 εxy = H12 + H21.
        ε = tensor_deformaciones(H2)
        @test cerca(alargamiento_unitario(ε, [1, 0, 0]), 4e-4)
        @test cerca(distorsion_angular(ε, [1, 0, 0], [0, 1, 0]), 3e-4 + (-1e-4))
        @test_throws ArgumentError distorsion_angular(ε, [1, 0, 0], [1, 1, 0])
        # Galga a 45°: ε(45°) = (εx + εy + γ)/2 (fórmula de la roseta, a mano).
        εx, εy, γ = ε[1, 1], ε[2, 2], 2ε[1, 2]
        @test cerca(alargamiento_unitario(ε, [1, 1, 0]), (εx + εy + γ) / 2)
    end

    @testset "Roseta rectangular: inversión contra el tensor conocido" begin
        ε = [5e-4 1.5e-4 0; 1.5e-4 -2e-4 0; 0 0 0]
        a = alargamiento_unitario(ε, [1, 0, 0])
        b = alargamiento_unitario(ε, [1, 1, 0])
        c = alargamiento_unitario(ε, [0, 1, 0])
        r = deformaciones_roseta_rectangular(a, b, c)
        @test cerca([r.eps_x, r.eps_y, r.gamma_xy], [5e-4, -2e-4, 3e-4]; atol = 1e-18)
    end

    @testset "Tensiones: tensor común de resistencia en SI" begin
        # σA de resistencia (MPa) pasado a Pa: principales exactos 60, 20, −40 MPa.
        σA = [24.0 48.0 0.0; 48.0 -4.0 0.0; 0.0 0.0 20.0] * MPa
        p = principales(σA)
        @test cerca(p.valores, [60, 20, -40] * MPa; atol = 1e-6)
        @test cerca(p.vectores[:, 1], [0.8, 0.6, 0]; atol = 1e-12)
        @test cerca(p.vectores[:, 3], [0.6, -0.8, 0]; atol = 1e-12)
        @test det(p.vectores) ≈ 1
        @test cerca(rotar_tensor(σA, p.Q), Diagonal([60, 20, -40] * MPa); atol = 1e-6)
        @test cerca(principales_cubica(σA), [60, 20, -40] * MPa; rtol = 1e-8)
        I1, I2, I3 = invariantes(σA)
        @test cerca([I1, I2, I3], [40 * MPa, -2000 * MPa^2, -48000 * MPa^3])
        # Plano (1,2,2)/3: σn = 280/9 MPa y τ = 200√2/9 MPa (exactos).
        r = componentes_plano(σA, [1, 2, 2])
        @test cerca(r.sigma_n, 280 / 9 * MPa)
        @test cerca(r.tau, 200sqrt(2) / 9 * MPa)
        @test abs(dot(r.tau_vec, normalizar([1, 2, 2]))) <= 1e-12 * MPa
        # Mohr
        c = circulos_mohr(p.valores)
        @test cerca(c.r13, 50MPa; atol = 1e-6)
        @test cerca(tau_max(p.valores), 50MPa; atol = 1e-6)
        @test_throws ArgumentError circulos_mohr([1.0, 2.0, 3.0])
        # Cambio de ejes: girar 30° alrededor de z conserva los invariantes.
        Q = matriz_rotacion_ejes([0, 0, 1], π / 6)
        @test es_ortogonal(Q; propia = true)
        @test cerca(collect(invariantes(rotar_tensor(σA, Q))), [I1, I2, I3]; rtol = 1e-12)
        @test_throws ArgumentError vector_tension([1.0 2.0 0; 0 1 0; 0 0 1], [1, 0, 0])
    end

    @testset "B-01: tensor [[a, b, 0], [b, a, 0], [0, 0, c]] (benchmarks.md)" begin
        # Principales a + b, a − b y c; I1 = 2a + c, I2 = a² − b² + 2ac, I3 = (a² − b²) c.
        a, b, c = 50MPa, 30MPa, -20MPa
        σ = [a b 0; b a 0; 0 0 c]
        @test cerca(principales(σ).valores, [a + b, a - b, c]; atol = 1e-6)
        @test cerca(principales_cubica(σ), [a + b, a - b, c]; rtol = 1e-8)
        @test cerca(collect(invariantes(σ)), [2a + c, a^2 - b^2 + 2a * c, (a^2 - b^2) * c])
        # Direcciones: (1, 1, 0)/√2 para a + b y (1, −1, 0)/√2 para a − b.
        v = principales(σ).vectores
        @test abs(abs(dot(v[:, 1], [1, 1, 0] / sqrt(2))) - 1) <= 1e-12
        @test abs(abs(dot(v[:, 2], [1, -1, 0] / sqrt(2))) - 1) <= 1e-12
    end

    @testset "Estado plano: tangencial máxima dentro o fuera del plano" begin
        # Biaxial igual (εx = εy, γ = 0) en tensión plana: σx = σy = E ε/(1 − ν), σz = 0.
        # El círculo del plano xy es un punto; τmax = σx/2 está en planos a 45° que
        # contienen la dirección z (contraste a mano).
        ε0 = 5e-4
        ps = tensor_estado_plano(:tension_plana, [ε0, ε0, 0.0], E_ACERO, NU_ACERO)
        σb = E_ACERO * ε0 / (1 - NU_ACERO)
        λ = principales(ps.sigma).valores
        @test cerca(λ, [σb, σb, 0.0]; atol = 1e-6)
        @test cerca(tau_max(λ), σb / 2; rtol = 1e-12)
        @test cerca(ps.eps[3, 3], -2NU_ACERO * ε0 / (1 - NU_ACERO))
        # Deformación plana con el mismo ε: σz = ν(σx + σy) ≠ 0.
        pd = tensor_estado_plano(:deformacion_plana, [ε0, ε0, 0.0], E_ACERO, NU_ACERO)
        σd = E_ACERO * ε0 / ((1 + NU_ACERO) * (1 - 2NU_ACERO))
        @test cerca(diag(pd.sigma), [σd, σd, 2NU_ACERO * σd]; rtol = 1e-12)
    end

    # Reproducibilidad de la referencia del capítulo (rama del capítulo F01):
    # code/julia/referencia/generar_f01.jl debe regenerar data/referencia/f01.json
    # sin diferencias (ADR-002). Se omite si la rama no contiene esos ficheros.
    GENERADOR = normpath(joinpath(@__DIR__, "..", "..", "..", "referencia", "generar_f01.jl"))
    REFERENCIA = normpath(joinpath(@__DIR__, "..", "..", "..", "..", "..", "data", "referencia", "f01.json"))
    if isfile(GENERADOR) && isfile(REFERENCIA)
        @testset "generar_f01.jl reproduce f01.json" begin
            salida = joinpath(mktempdir(), "f01.json")
            proyecto = normpath(joinpath(@__DIR__, ".."))
            cmd = `$(Base.julia_cmd()) --project=$proyecto $GENERADOR $salida`
            @test success(pipeline(cmd; stdout = devnull))
            @test read(salida, String) == read(REFERENCIA, String)
        end
    end
end
