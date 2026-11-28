# Signos y unidades de src/tensiones.jl (contrato N1b, oleada-1.md §3).
#
# Convenio: planificacion/convenio-signos.md §1 y CONVENCIONES.tensiones.
# Unidades: SI coherente (Pa, m, adimensional, rad, J/m³).
#
# Recuento (H-05 de la revisión de N1b): el último bloque compara cadenas
# de CONVENCIONES con el convenio implementado (coherencia documental, no
# ciencia); el resto son comprobaciones científicas con valores cerrados o
# pruebas metamórficas.
#
# Tolerancias: rtol = 1e3·eps. Cada magnitud sale de unas decenas de
# operaciones sobre datos exactos o de eigen sobre una matriz 3×3 bien
# separada, sin resolver sistemas mal condicionados: el redondeo es ≲ 50·eps
# y se deja un margen de ×20. atol = rtol × escala de la magnitud (σ₀, ε₀…)
# para las componentes nulas. Las pruebas de homogeneidad con un factor
# potencia de 2 son exactas (multiplicar por 2^k no redondea). El límite
# ν → ½⁻ usa rtol = 10·eps/(1 − 2ν): el redondeo de ν (≈ eps) se amplifica
# en 1 − 2ν.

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
        # Fórmula de Cauchy t = σ n̂ sobre las caras coordenadas: la tracción
        # sobre la cara i es la fila (o columna) i. Con σ simétrica, este test
        # no distingue σ n̂ de σᵀ n̂ (H-04); el convenio de índices lo fija la
        # simetría junto con el test de cortante anterior.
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
        # γ > 0 ⇒ τ > 0 (τ = Gγ, mismo signo), en 3D y en tensión plana.
        γ = 2e-4
        @test tension_desde_deformacion([0 γ/2 0; γ/2 0 0; 0 0 0], E, ν)[1, 2] > 0
        @test (matriz_constitutiva(:tension_plana, E, ν) * [0.0, 0.0, γ])[3] ≈ modulo_cortante(E, ν) * γ rtol = RTOL_T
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
        @test tau_max(pr.valores) ≈ τ rtol = RTOL_T                   # radio del círculo grande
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

    @testset "Unidades: homogeneidad y valores absolutos en SI" begin
        # La homogeneidad (σ ∝ E, ε ∝ 1/E, I_k ∝ escala^k) detecta conversiones
        # que dependan de la magnitud, pero NO un factor constante oculto (por
        # ejemplo, MPa en lugar de Pa): eso lo detectan los valores absolutos
        # de más abajo (W = σ0²/(2E), ε = σ/E) y los valores cerrados de
        # test_tensiones.jl (H-03). Con un factor potencia de 2 la escala es
        # exacta en coma flotante.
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

    @testset "Límite ν → ½⁻ (casi incompresible) y validación de ν (H-01, H-02)" begin
        # Deformación plana: D₁₁·(1 − 2ν) = E(1 − ν)/(1 + ν) → E/3 y D₃₃ = G
        # → E/3, pero D₁₁ → ∞: bloqueo volumétrico (la rigidez volumétrica
        # domina y el condicionamiento crece como 2/(1 − 2ν)). En tensión
        # plana D se mantiene finita: D₁₁ = E/(1 − ν²) → 4E/3.
        for δ in (1e-2, 1e-4, 1e-6)
            nu = 0.5 - δ
            r = 10 * eps() / (1 - 2nu)
            Ddp = matriz_constitutiva(:deformacion_plana, E, nu)
            @test Ddp[1, 1] * (1 - 2nu) ≈ E * (1 - nu) / (1 + nu) rtol = r
            @test Ddp[3, 3] ≈ modulo_cortante(E, nu) rtol = r
            @test cond(Ddp) ≈ 2 / (1 - 2nu) rtol = 1e3 * r
            @test matriz_constitutiva(:tension_plana, E, nu)[1, 1] ≈ E / (1 - nu^2) rtol = RTOL_T
        end
        @test isapprox(matriz_constitutiva(:deformacion_plana, E, 0.5 - 1e-6)[1, 1] * 2e-6, E / 3; rtol = 1e-5)
        @test isapprox(matriz_constitutiva(:tension_plana, E, 0.5 - 1e-6)[1, 1], 4E / 3; rtol = 1e-5)
        # Mensajes distintos para ν = ½, ν > ½ y ν ≤ −1.
        m(nu) = try comprobar_elasticas(E, nu); "" catch e; e.msg end
        @test occursin("incompresible", m(0.5)) && occursin("bloqueo volumétrico", m(0.5))
        @test occursin("K = E/(3(1 − 2ν)) < 0", m(0.6)) && occursin("también en tensión plana", m(0.6))
        @test occursin("G = E/(2(1 + ν)) ≤ 0", m(-1.0))
        @test_throws ArgumentError matriz_constitutiva(:tension_plana, E, 0.5)   # la cota es del material
    end

    @testset "Validación de entradas (H-06, H-12)" begin
        @test_throws ArgumentError deformacion_z_tension_plana(1e-4, 1e-4, 1.0)
        @test_throws ArgumentError tension_z_deformacion_plana(1e8, 1e8, 0.5)
        @test_throws ArgumentError voigt_deformacion(zeros(2, 2))
        @test_throws ArgumentError voigt_tension([1.0 2 0; 0 1 0; 0 0 1])
        @test deformacion_z_tension_plana(1e-4, 1e-4, 0.0) == 0.0
        # es_ortogonal: tolerancia absoluta con nombre atol.
        Q = matriz_rotacion_ejes(ez, 0.3)
        @test es_ortogonal(Q; atol = 1e-12)
        @test !es_ortogonal(Q + 1e-9 * ones(3, 3); atol = 1e-12)
        @test es_ortogonal(Q + 1e-9 * ones(3, 3); atol = 1e-6)
        @test vector_unitario([3.0, 0, 4]) == [0.6, 0, 0.8]
        @test es_tensor_simetrico([1.0 2 0; 2 1 0; 0 0 1]) && !es_tensor_simetrico(ones(2, 2))
    end

    @testset "CONVENCIONES.tensiones recoge el convenio implementado (documental)" begin
        c = CONVENCIONES.tensiones
        @test c.signo == "tracción positiva"
        @test occursin("dirección j sobre el plano de normal i", c.indices)
        @test occursin("γ_ij = 2ε_ij", c.deformaciones)
        @test occursin("[εx, εy, εz, γxy, γxz, γyz]", c.voigt)
        @test occursin("λ₁ ≥ λ₂ ≥ λ₃", c.principales)
        @test occursin("A' = Q A Qᵀ", c.cambio_de_base)
    end
end
