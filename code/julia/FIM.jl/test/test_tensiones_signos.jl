# Signos y unidades de src/tensiones.jl (contrato N1b, oleada-1.md §3).
#
# Convenio: planificacion/convenio-signos.md §1 y CONVENCIONES.tensiones.
# Unidades: SI coherente (Pa, m, adimensional, rad, J/m³).
#
# Tolerancias: rtol = 1e3·eps. Cada magnitud sale de unas decenas de
# operaciones sobre datos exactos o de eigen sobre una matriz 3×3 bien
# separada, sin resolver sistemas mal condicionados: el redondeo es ≲ 50·eps
# y se deja un margen de ×20. atol = rtol × escala de la magnitud (σ₀, ε₀…)
# para las componentes nulas. Las pruebas de homogeneidad con un factor
# potencia de 2 son exactas (multiplicar por 2^k no redondea).

using LinearAlgebra

# `cerca(a, b; rtol, atol)` (|a − b| ≤ atol + rtol·|b|) está definida en
# test_tensiones.jl, que runtests.jl incluye antes.
const RTOL_T = 1e3 * eps()

@testset "Tensiones: signos y unidades (N1b)" begin
    E, ν = 210e9, 0.3                    # acero de la especificación §5 [Pa, —]
    σ0 = 100e6                           # Pa
    ex, ey, ez = [1.0, 0, 0], [0.0, 1, 0], [0.0, 0, 1]

    @testset "Tracción positiva y convenio de índices σ_ij" begin
        σ = Matrix(Diagonal([σ0, 0, 0]))
        # La componente normal es positiva en las dos caras (normal +x y −x).
        @test componentes_plano(σ, ex).sigma_n ≈ σ0 rtol = RTOL_T
        @test componentes_plano(σ, -ex).sigma_n ≈ σ0 rtol = RTOL_T
        @test componentes_plano(-σ, ex).sigma_n ≈ -σ0 rtol = RTOL_T     # compresión < 0
        # σ_xy = τ > 0: en la cara de normal +x la tracción apunta según +y;
        # en la de normal −x, según −y (acción y reacción).
        τ = 30e6
        σc = [0 τ 0; τ 0 0; 0 0 0]
        @test cerca(vector_tension(σc, ex), [0, τ, 0]; atol = RTOL_T * τ, rtol = RTOL_T)
        @test cerca(vector_tension(σc, -ex), [0, -τ, 0]; atol = RTOL_T * τ, rtol = RTOL_T)
        # σ[i, j]: componente j sobre el plano de normal i (fila i = t sobre la cara i).
        σg = [10.0 2 3; 2 20 4; 3 4 30] * 1e6
        for i in 1:3
            n = zeros(3); n[i] = 1
            @test cerca(vector_tension(σg, n), σg[i, :]; atol = RTOL_T * 30e6, rtol = RTOL_T)
        end
    end

    @testset "Deformaciones: alargamiento y distorsión ingenieril" begin
        ε0 = 4e-4
        # Alargamiento unitario positivo si la fibra se alarga.
        @test alargamiento_unitario(tensor_deformaciones(Matrix(Diagonal([ε0, 0, 0]))), ex) ≈ ε0 rtol = RTOL_T
        @test alargamiento_unitario(tensor_deformaciones(Matrix(Diagonal([-ε0, 0, 0]))), ex) ≈ -ε0 rtol = RTOL_T
        # H = [0 a; b 0]: la fibra x gira +b (antihoraria) y la y gira −a; el
        # ángulo recto disminuye a + b > 0 ⇒ γ_xy = a + b > 0 (ingenieril).
        a, b = 1e-4, 3e-4
        H = [0 a 0; b 0 0; 0 0 0]
        ε = tensor_deformaciones(H)
        @test distorsion_angular(ε, ex, ey) ≈ a + b rtol = RTOL_T
        @test voigt_deformacion(ε)[4] ≈ a + b rtol = RTOL_T          # γxy = 2εxy en Voigt
        @test tensor_giro(H)[2, 1] ≈ (b - a) / 2 rtol = RTOL_T        # giro medio antihorario
    end

    @testset "Signos físicos de la ley constitutiva" begin
        # Tracción uniaxial: contracción lateral (Poisson) y aumento de volumen.
        ε = deformacion_desde_tension(Matrix(Diagonal([σ0, 0, 0])), E, ν)
        @test ε[1, 1] > 0 && ε[2, 2] < 0 && ε[3, 3] < 0
        @test deformacion_volumetrica(ε) > 0                          # (1 − 2ν)σ0/E > 0
        # Compresión hidrostática p > 0 (σ = −pI): el volumen disminuye.
        p = 50e6
        εh = deformacion_desde_tension(-p * Matrix(1.0I, 3, 3), E, ν)
        @test deformacion_volumetrica(εh) < 0
        @test densidad_energia(-p * Matrix(1.0I, 3, 3), εh) > 0
        # Estados planos con tracción biaxial: la lámina adelgaza (εz < 0) y
        # el sólido coartado desarrolla σz > 0.
        ps = tensor_estado_plano(:tension_plana, [3e-4, 3e-4, 0.0], E, ν)
        pd = tensor_estado_plano(:deformacion_plana, [3e-4, 3e-4, 0.0], E, ν)
        @test ps.eps[3, 3] < 0 && pd.sigma[3, 3] > 0
        # γ > 0 ⇒ τ > 0 (τ = Gγ, mismo signo).
        @test matriz_constitutiva(:tension_plana, E, ν)[3, 3] > 0
    end

    @testset "Principales y cambio de ejes: orden y orientación" begin
        τ = 40e6
        σc = [0 τ 0; τ 0 0; 0 0 0]                      # cortante puro
        pr = principales(σc)
        @test cerca(pr.valores, [τ, 0, -τ]; atol = RTOL_T * τ, rtol = RTOL_T)   # λ₁ ≥ λ₂ ≥ λ₃
        # Tracción máxima a +45° de x (dirección (1, 1, 0)/√2) y compresión a −45°.
        @test cerca(pr.vectores[:, 1], [1, 1, 0] / sqrt(2); atol = RTOL_T, rtol = 0.0)
        @test cerca(abs.(pr.vectores[:, 3]), [1, 1, 0] / sqrt(2); atol = RTOL_T, rtol = 0.0)
        @test det(pr.vectores) ≈ 1 atol = RTOL_T                       # base dextrógira
        @test tau_max(pr.valores) ≥ 0
        # Girar los ejes θ alrededor de +z (regla de la mano derecha): la fila 1
        # de Q es x' = (cos θ, sen θ, 0). Uniaxial σx = σ0:
        # σ'x'x' = σ0 cos²θ, σ'x'y' = −σ0 sen θ cos θ.
        θ = π / 6
        Q = matriz_rotacion_ejes(ez, θ)
        @test cerca(Q[1, :], [cos(θ), sin(θ), 0]; atol = RTOL_T, rtol = 0.0)
        σp = rotar_tensor(Matrix(Diagonal([σ0, 0, 0])), Q)
        @test σp[1, 1] ≈ σ0 * cos(θ)^2 rtol = RTOL_T
        @test σp[1, 2] ≈ -σ0 * sin(θ) * cos(θ) rtol = RTOL_T
    end

    @testset "Unidades: homogeneidad sin conversiones ocultas" begin
        # Con un factor potencia de 2 la escala es exacta en coma flotante.
        α = 2.0^-20                                     # orden de Pa → MPa
        for tipo in (:tension_plana, :deformacion_plana, :tridimensional)
            @test matriz_constitutiva(tipo, α * E, ν) == α * matriz_constitutiva(tipo, E, ν)
        end
        λ, μ = constantes_lame(E, ν)
        @test constantes_lame(α * E, ν) == (lambda = α * λ, mu = α * μ)
        ε = [4e-4 1e-4 0; 1e-4 -2e-4 0; 0 0 1e-4]
        σ = tension_desde_deformacion(ε, E, ν)
        @test tension_desde_deformacion(ε, α * E, ν) == α * σ        # σ ∝ E
        @test deformacion_desde_tension(σ, α * E, ν) == deformacion_desde_tension(σ, E, ν) / α   # ε ∝ 1/E
        # Invariantes: I1 en Pa, I2 en Pa², I3 en Pa³.
        I1, I2, I3 = invariantes(σ)
        @test collect(invariantes(α * σ)) == [α * I1, α^2 * I2, α^3 * I3]
        # Densidad de energía en J/m³: uniaxial W = σ0²/(2E) (forma cerrada).
        εu = deformacion_desde_tension(Matrix(Diagonal([σ0, 0, 0])), E, ν)
        W = densidad_energia(Matrix(Diagonal([σ0, 0, 0])), εu)
        @test W ≈ σ0^2 / (2E) rtol = RTOL_T                           # 23 809,5… J/m³
        @test 2.38e4 < W < 2.39e4
        # Orden de magnitud SI del acero: σ = 250 MPa ⇒ ε = σ/E ≈ 1,19·10⁻³.
        @test deformacion_desde_tension(Matrix(Diagonal([250e6, 0, 0])), E, ν)[1, 1] ≈ 250e6 / E rtol = RTOL_T
        # E y ν intercambiados: error razonado.
        e = try constantes_lame(ν, E) catch e; e end
        @test e isa ArgumentError && occursin("intercambiado", e.msg)
    end

    @testset "CONVENCIONES.tensiones recoge el convenio implementado" begin
        c = CONVENCIONES.tensiones
        @test c.signo == "tracción positiva"
        @test occursin("dirección j sobre el plano de normal i", c.indices)
        @test occursin("γ_ij = 2ε_ij", c.deformaciones)
        @test occursin("[εx, εy, εz, γxy, γxz, γyz]", c.voigt)
        @test occursin("λ₁ ≥ λ₂ ≥ λ₃", c.principales)
        @test occursin("A' = Q A Qᵀ", c.cambio_de_base)
    end
end
