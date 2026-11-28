# N3: gravedad_local, B-25 (voladizo inclinado con peso propio), propiedades
# de secciones, centroide y centro de gravedad, y geometria_colector.
# Requiere test_benchmarks_basicos.jl, test_benchmarks_distribuidas.jl y
# test_benchmarks_porticos.jl (contrastes y ejemplos de N2).

using LinearAlgebra

include(joinpath(pkgdir(FIM), "analiticas", "colector.jl"))
include(joinpath(pkgdir(FIM), "ejemplos", "colector.jl"))

const AC = AnaliticaColector

@testset "Colector: secciones, masas, geometría y B-25 (N3)" begin

    @testset "gravedad_local: proyección del peso en ejes locales" begin
        q = 308.0
        # Elemento horizontal: (0, −q), igual que qȳ = −q de N2b.
        @test gravedad_local([0.0, 2.0], [0.0, 0.0]; q) == (0.0, -q)
        # Brazo ascendente (β = α): componente axial hacia i.
        α = deg2rad(25); L = 2.8
        qa = gravedad_local([0.0, L * cos(α)], [0.0, L * sin(α)]; q)
        # c y s salen de dx/L y dy/L (redondeo ≤ 2 eps cada uno).
        @test all(isapprox.(qa, (-q * sin(α), -q * cos(α)); atol = 4eps() * q, rtol = 0))
        @test qa[1] < 0
        # Brazo descendente (β = −α): componente axial hacia j.
        qd = gravedad_local([0.0, L * cos(α)], [0.0, -L * sin(α)]; q)
        @test all(isapprox.(qd, (q * sin(α), -q * cos(α)); atol = 4eps() * q, rtol = 0))
        @test qd[1] > 0
        # Barras verticales: solo axil.
        @test gravedad_local([0.0, 0.0], [0.0, 3.0]; q) == (-q, 0.0)      # ascendente
        @test gravedad_local([0.0, 0.0], [3.0, 0.0]; q) == (q, 0.0)       # descendente
        # Recomposición: qx x̄ + qy ȳ = (0, −q) para cualquier orientación.
        for β in range(-π, π; length = 13)[1:end-1]
            ex, ey = [0.3, 0.3 + 1.7cos(β)], [-0.2, -0.2 + 1.7sin(β)]
            qx, qy = gravedad_local(ex, ey; q)
            _, c, s = geometria_barra2d(ex, ey)
            @test isapprox(qx * c - qy * s, 0.0; atol = 8eps() * q)
            @test isapprox(qx * s + qy * c, -q; atol = 8eps() * q)
        end
        # Contraste con N2b: en un elemento horizontal las cargas nodales
        # equivalentes son las de qȳ = −q, y en uno inclinado su resultante
        # es el peso total (0, −qL).
        ex, ey = [0.0, 2.0], [0.0, 0.0]
        qh = gravedad_local(ex, ey; q)
        @test cargas_nodales_equivalentes_viga2d(ex, ey; qx = qh[1], qy = qh[2]) ==
              cargas_nodales_equivalentes_viga2d(ex, ey; qy = -q)
        ex, ey = [0.0, L * cos(α)], [0.0, L * sin(α)]
        qx, qy = gravedad_local(ex, ey; q)
        fe = cargas_nodales_equivalentes_viga2d(ex, ey; qx, qy)
        @test isapprox(fe[1] + fe[4], 0.0; atol = 10eps() * q * L)
        @test isapprox(fe[2] + fe[5], -q * L; atol = 10eps() * q * L)
        @test_throws ArgumentError gravedad_local(ex, ey; q = -1.0)
        @test_throws ArgumentError gravedad_local(ex, ey; q = NaN)
    end

    @testset "B-25 · analítica: Clapeyron frente a ½∫(M²/EI + N²/EA)" begin
        d = DATOS_B25
        q = d.rho * d.g * d.A
        for β in (d.alpha, π - d.alpha)
            r = AC.b25(; L = d.L, beta = β, d.E, d.A, d.I, q, cargas = [(d.L / 2, d.P), (d.L, d.P)], x = [0.0])
            # Gauss–Legendre de 3 puntos en cada tramo sin cargas puntuales
            # interiores: exacto para M² y N² (grado ≤ 4).
            ξg = (-sqrt(3 / 5), 0.0, sqrt(3 / 5)); wg = (5 / 9, 8 / 9, 5 / 9)
            U = 0.0
            for (a, b) in ((0.0, d.L / 2), (d.L / 2, d.L))
                for (ξ, w) in zip(ξg, wg)
                    x = (a + b) / 2 + (b - a) / 2 * ξ
                    U += w * (b - a) / 2 * (r.M(x, :derecha)^2 / (d.E * d.I) + r.N(x, :derecha)^2 / (d.E * d.A)) / 2
                end
            end
            @test isapprox(U, r.U; rtol = 1e-13)
            # dM/dξ = −V (diferencia centrada exacta para M cuadrático en el tramo).
            x, h = 0.7, 0.1
            @test isapprox((r.M(x + h, :derecha) - r.M(x - h, :derecha)) / 2h, -r.V(x, :derecha); rtol = 1e-12)
        end
    end

    @testset "B-25 · voladizo inclinado con peso propio y pesos" begin
        d = DATOS_B25
        for lado in (:derecho, :izquierdo), n in (4, 8)
            s = resolver_b25(; d..., n, lado)
            c = comprobar_b25(s, ref_b25(s; d...); d...)
            @test sin_fallos(c) == String[]
            @test length(nombres(c, VI)) == 7
        end
        # Cifras de la analítica de F02 (redondeadas a la última cifra escrita).
        s = resolver_b25(; d...)
        @test abs(s.q - 308.034) <= 0.5e-3
        @test abs(-s.ul[end, 2] - 2.99761e-3) <= 0.5e-8               # flecha normal en la punta
        @test abs(-s.ul[end, 3] - 1.51202e-3) <= 0.5e-8               # giro (horario) en la punta
        @test abs(s.esf[1].M[1] - (-5662.15)) <= 0.005
        @test abs(s.esf[1].V[1] - (-2956.82)) <= 0.005
        @test abs(s.esf[1].N[1] - (-1378.79)) <= 0.005
        @test abs(s.ul[end, 1] - (-3.14322e-6)) <= 0.5e-11
        # Brazo izquierdo: mismas flechas físicas u_y; u_z y M cambian de signo.
        si = resolver_b25(; d..., lado = :izquierdo)
        tol = 10rtol_resolucion(s.diagnostico.condicion)
        @test isapprox([f[1] for f in si.fis], [f[1] for f in s.fis]; rtol = tol, atol = tol * maximum(abs, s.u))
        @test isapprox([f[2] for f in si.fis], -[f[2] for f in s.fis]; rtol = tol, atol = tol * maximum(abs, s.u))
        @test isapprox(si.esf[1].M[1], -s.esf[1].M[1]; rtol = 1e3 * tol)
        # Sin peso propio (ρ = 0), B-25 es B-22 bit a bit.
        s0 = resolver_b25(; d..., rho = 0.0)
        s22 = resolver_b22(; L = d.L, alpha = d.alpha, E = d.E, A = d.A, I = d.I, P = d.P, n = d.n)
        @test s0.u == s22.u && s0.r == s22.r
        @test all(s0.esf[e].M == s22.esf[e].M && s0.esf[e].V == s22.esf[e].V for e in 1:d.n)
        @test_throws ArgumentError resolver_b25(; d..., n = 3)
        @test_throws ArgumentError resolver_b25(; d..., lado = :arriba)
        @test_throws ArgumentError resolver_b25(; d..., mutacion = :otra)
    end

    @testset "B-25 · metatests" begin
        d = DATOS_B25
        for lado in (:derecho, :izquierdo)
            a = ref_b25(resolver_b25(; d..., lado); d...)
            # E perturbado solo en el motor: fallan todas las VI y nada más.
            for x in comprobar_b25(resolver_b25(; d..., lado, fE1 = 2.0), a; d...)
                @test x.cumple == (x.categoria != VI)
            end
            # Proyección del peso mutada: fallan todas las VI.
            c = comprobar_b25(resolver_b25(; d..., lado, mutacion = :proyeccion), a; d...)
            @test all(!x.cumple for x in c if x.categoria == VI)
            # Espejo (qȳ con el signo cambiado): fallan todas las VI salvo ū,
            # que solo depende de qx̄ y de los pesos puntuales (sin cambio).
            c = comprobar_b25(resolver_b25(; d..., lado, mutacion = :espejo), a; d...)
            @test [x.nombre for x in c if x.categoria == VI && x.cumple] ==
                  ["desplazamientos axiles nodales ū frente a la superposición"]
        end
    end

    @testset "Secciones: motor frente a fórmulas cerradas" begin
        # Dimensiones sintéticas (m); no son datos de catálogo.
        for (b, h) in ((0.05, 0.12), (0.3, 0.02))
            p = propiedades_seccion(:rectangular; b, h, clase = "SIN")
            a = AC.rectangulo(b, h)
            @test isapprox(p.A, a.A; rtol = 4eps()) && isapprox(p.I, a.I; rtol = 4eps())
            @test isapprox(p.W_el, a.W_el; rtol = 8eps()) && isapprox(p.y_G, h / 2; rtol = 4eps())
        end
        for (b, h, t) in ((0.06, 0.12, 4e-3), (0.1, 0.1, 8e-3))
            p = propiedades_seccion(:tubo_rectangular; b, h, t, clase = "IDE")
            a = AC.tubo_rectangular(b, h, t)
            # Cancelación b h³ − b_i h_i³: amplificación b h³/(12 I) < 10.
            @test isapprox(p.A, a.A; rtol = 100eps()) && isapprox(p.I, a.I; rtol = 100eps())
            @test isapprox(p.W_el, a.W_el; rtol = 100eps())
        end
        for (h, b, tw, tf, r) in ((0.2, 0.1, 5.6e-3, 8.5e-3, 12e-3), (0.3, 0.15, 7e-3, 11e-3, 15e-3),
                                  (0.15, 0.08, 5e-3, 7e-3, 0.0))
            p = propiedades_seccion(:doble_t; h, b, tw, tf, r, clase = "SIN")
            a = AC.doble_t(h, b, tw, tf, r)
            @test isapprox(p.A, a.A; rtol = 100eps()) && isapprox(p.I, a.I; rtol = 100eps())
            @test isapprox(p.y_G, h / 2; rtol = 100eps()) && isapprox(p.W_el, a.W_el; rtol = 100eps())
        end
    end

    @testset "Secciones: integración poligonal independiente (Green)" begin
        # Rectángulo y tubo: polígonos exactos.
        b, h, t = 0.06, 0.12, 4e-3
        rect = AC.propiedades_poligono([-b / 2, b / 2, b / 2, -b / 2], [0.0, 0.0, h, h])
        hueco = AC.propiedades_poligono([-b / 2 + t, -b / 2 + t, b / 2 - t, b / 2 - t], [t, h - t, h - t, t])  # horario
        pt = propiedades_seccion(:tubo_rectangular; b, h, t, clase = "IDE")
        At = rect.A + hueco.A
        It = rect.I + rect.A * (rect.v_G - h / 2)^2 + hueco.I + hueco.A * (hueco.v_G - h / 2)^2
        @test isapprox(pt.A, At; rtol = 100eps()) && isapprox(pt.I, It; rtol = 100eps())
        # Perfil en I sin acuerdos: polígono exacto.
        pI = propiedades_seccion(:doble_t; h = 0.15, b = 0.08, tw = 5e-3, tf = 7e-3, clase = "SIN")
        g0 = AC.propiedades_poligono(AC.contorno_doble_t(0.15, 0.08, 5e-3, 7e-3, 0.0; segmentos = 1)...)
        @test isapprox(pI.A, g0.A; rtol = 100eps()) && isapprox(pI.I, g0.I; rtol = 100eps())
        # Con acuerdos: polígonos inscritos con N y 2N cuerdas (error O(N⁻²))
        # y extrapolación de Richardson (error O(N⁻⁴)).
        dims = (0.2, 0.1, 5.6e-3, 8.5e-3, 12e-3)
        p = propiedades_seccion(:doble_t; h = dims[1], b = dims[2], tw = dims[3], tf = dims[4], r = dims[5], clase = "SIN")
        g1 = AC.propiedades_poligono(AC.contorno_doble_t(dims...; segmentos = 200)...)
        g2 = AC.propiedades_poligono(AC.contorno_doble_t(dims...; segmentos = 400)...)
        e1, e2 = (g1.I - p.I) / p.I, (g2.I - p.I) / p.I
        @test 3.9 < e1 / e2 < 4.1                                           # orden 2
        @test isapprox((4g2.A - g1.A) / 3, p.A; rtol = 1e-10)
        @test isapprox((4g2.I - g1.I) / 3, p.I; rtol = 1e-10)
        @test isapprox(g2.v_G, dims[1] / 2; atol = 100eps() * dims[1])
    end

    @testset "Secciones: masa lineal, clases y errores" begin
        p = propiedades_seccion(:rectangular; b = 0.05, h = 0.1, clase = "SIN", rho = 7850)
        @test p.masa_lineal == 7850 * p.A
        @test propiedades_seccion(:rectangular; b = 0.05, h = 0.1, clase = "HIP").masa_lineal === nothing
        @test p.dimensiones == (b = 0.05, h = 0.1)
        @test CLASES_DATO == ("DOC-LA", "DOC-OP", "NOR", "MED", "NUM", "IDE", "SIN", "HIP")
        @test_throws ArgumentError propiedades_seccion(:rectangular; b = 0.05, h = 0.1, clase = "inventada")
        @test_throws ArgumentError propiedades_seccion(:rectangular; b = 0.05, clase = "SIN")
        @test_throws ArgumentError propiedades_seccion(:rectangular; b = 0.05, h = 0.1, t = 1e-3, clase = "SIN")
        @test_throws ArgumentError propiedades_seccion(:tubo_rectangular; b = 0.05, h = 0.1, t = 0.03, clase = "IDE")
        @test_throws ArgumentError propiedades_seccion(:doble_t; h = 0.2, b = 0.1, tw = 0.006, tf = 0.008, r = 0.05, clase = "SIN")
        @test_throws ArgumentError propiedades_seccion(:doble_t; h = 0.2, b = 0.1, tw = 0.006, tf = 0.008, r = -1e-3, clase = "SIN")
        @test_throws ArgumentError propiedades_seccion(:circular; d = 0.1, clase = "SIN")
        @test_throws ArgumentError propiedades_seccion(:rectangular; b = -0.05, h = 0.1, clase = "SIN")
    end

    @testset "Centroide geométrico y centro de gravedad" begin
        # Caso exacto (valores representables).
        @test centro_gravedad([(m = 2.0, xi = 1.0, eta = 0.0), (m = 6.0, xi = -1.0, eta = 2.0)]) == (8.0, -0.5, 1.5)
        # Definición: Σ m (ξ − ξ_G) = 0 y Σ m (η − η_G) = 0.
        comp = [(m = 12.0, xi = 0.0, eta = -0.3), (m = 35.5, xi = 1.4, eta = 0.4),
                (m = 35.5, xi = -1.4, eta = 0.4), (m = 4.2, xi = 0.0, eta = 1.71)]
        mt, ξG, ηG = centro_gravedad(comp)
        @test mt == sum(c.m for c in comp)
        @test abs(sum(c.m * (c.xi - ξG) for c in comp)) <= 10eps() * sum(c.m * abs(c.xi) for c in comp)
        @test abs(sum(c.m * (c.eta - ηG) for c in comp)) <= 10eps() * sum(c.m * abs(c.eta) for c in comp)
        @test abs(ξG) <= 10eps()                                              # simetría
        # Centroide geométrico ≠ centro de masas si las densidades difieren:
        # dos barras de igual longitud y distinta masa lineal.
        partes = [(medida = 1.0, xi = 0.0, eta = 0.0), (medida = 1.0, xi = 0.0, eta = 1.0)]
        @test centroide_geometrico(partes) == (2.0, 0.0, 0.5)
        @test centro_gravedad([(m = 3.0, xi = 0.0, eta = 0.0), (m = 1.0, xi = 0.0, eta = 1.0)]) == (4.0, 0.0, 0.25)
        # Momento gravitatorio respecto del eje (especificación §3.2): el de cada
        # componente, −g m_k X_k(θ) con X_k = cos θ ξ_k − sen θ (η_k − e_g),
        # sumado, es par_gravitatorio con (m, ξ_G, η_G). Eje del tubo de
        # torsión detrás del vértice (e_g < 0, HIP de prueba).
        g = 9.81; e_g = -0.3
        Mg(θ, e) = -g * sum(c.m * (cos(θ) * c.xi - sin(θ) * (c.eta - e)) for c in comp)
        escala = g * sum(c.m * (abs(c.xi) + abs(c.eta) + abs(e_g)) for c in comp)
        for θ in (-1.2, -0.3, 0.0, 0.4, 1.5)
            @test abs(par_gravitatorio(θ; m = mt, xi_G = ξG, eta_G = ηG, e_g, g) - Mg(θ, e_g)) <= 20eps() * escala
            # G sobre el eje óptico: M_g = m g (η_G − e_g) sen θ.
            @test isapprox(par_gravitatorio(θ; m = mt, eta_G = ηG, e_g, g), mt * g * (ηG - e_g) * sin(θ);
                           atol = 10eps() * escala)
        end
        @test par_gravitatorio(0.0; m = mt, eta_G = ηG, e_g) == 0                # apertura al cénit
        @test par_gravitatorio(0.4; m = mt, eta_G = ηG, e_g) > 0                 # G delante del eje: antihorario
        @test_throws ArgumentError par_gravitatorio(0.1; m = -1.0, eta_G = ηG, e_g)
        @test_throws ArgumentError par_gravitatorio(NaN; m = mt, eta_G = ηG, e_g)
        @test_throws ArgumentError centro_gravedad(NamedTuple[])
        @test_throws ArgumentError centro_gravedad([(m = -1.0, xi = 0.0, eta = 0.0)])
        @test_throws ArgumentError centro_gravedad([(m = 0.0, xi = 0.0, eta = 0.0)])
    end

    @testset "geometria_colector (especificación §3.2 y §4)" begin
        W, f = 5.76, 1.71
        e_g = -0.3                                     # eje del tubo de torsión detrás del vértice (HIP de prueba)
        for topologia in (:radial, :cadena), n_e in (1, 2, 4)
            G = geometria_colector(; e_g, n_e, topologia)
            np = 2n_e + 1
            @test size(G.propias) == (np, 2) && size(G.nudos) == (np, 2) && size(G.fisicas) == (np, 2)
            @test G.propias[1, :] == [0.0, e_g]                                # eje de seguimiento
            # Apoyos sobre la parábola, simétricos y en los centros de franja.
            for k in 2:np
                ξ, η = G.propias[k, :]
                @test η == ξ^2 / (4f)
            end
            @test G.propias[2:n_e+1, 1] == -G.propias[n_e+2:end, 1]
            @test isapprox(G.propias[n_e+1, 1], W / 2 - W / (4n_e); rtol = 4eps())
            # θ = 0: (X, Y) = (ξ, η − e_g); físicas (y, z) = (Y, −X).
            @test G.nudos ≈ hcat(G.propias[:, 1], G.propias[:, 2] .- e_g)
            @test G.fisicas == hcat(G.nudos[:, 2], -G.nudos[:, 1])
            # Conectividad base 1, sin repeticiones, todos los nudos usados y cada
            # elemento orientado alejándose del eje.
            T = G.topologia
            @test size(T) == (2n_e, 2) && eltype(T) == Int
            @test sort(unique(vec(T))) == collect(1:np)
            @test length(unique(Set.(eachrow(T)))) == size(T, 1)
            dist(k) = hypot(G.nudos[k, 1], G.nudos[k, 2])
            @test all(dist(T[e, 2]) > dist(T[e, 1]) for e in axes(T, 1))
            @test topologia === :radial ? all(T[:, 1] .== 1) : count(==(1), T[:, 1]) == 2
            # Arco tributario: suma = arco total; 0 en el eje.
            @test G.arco_tributario[1] == 0
            @test isapprox(sum(G.arco_tributario), 2longitud_arco_parabola(W / 2, f); rtol = 10eps())
        end
        G = geometria_colector(; e_g, n_e = 2)
        p = G.parametros
        @test isapprox(tan(p.phi_r / 2), W / (4f); rtol = 4eps())
        @test isapprox(rad2deg(p.phi_r), 80.2; atol = 0.05)                   # especificación §4.1
        @test isapprox(p.h_p, 1.21; atol = 0.005) && p.h_p == W^2 / (16f)
        @test isapprox(p.h_p, (W / 2)^2 / (4f); rtol = 4eps())                 # borde sobre la parábola
        @test G.clases.W == "DOC-OP" && G.clases.e_g == "HIP" && G.clases.n_e == "HIP"
        # Longitud de arco: fórmula cerrada frente a Simpson (independiente).
        for ξ in (0.3, 1.44, 2.88)
            @test isapprox(longitud_arco_parabola(ξ, f), AC.arco_parabola_simpson(ξ, f); rtol = 1e-12)
        end
        @test longitud_arco_parabola(-1.0, f) == -longitud_arco_parabola(1.0, f)
        # Giro de seguimiento θ: conserva distancias al eje; foco en
        # (−(f − e_g) sen θ, (f − e_g) cos θ) (§3.2); con θ > 0 se inclina hacia −X₂D (+z).
        for θ in (0.3, -0.8)
            Gθ = geometria_colector(; e_g, n_e = 2, theta = θ)
            @test all(isapprox(hypot(Gθ.nudos[k, :]...), hypot(G.nudos[k, :]...); rtol = 4eps()) for k in 2:5)
            @test all(isapprox.(Gθ.foco, (-(f - e_g) * sin(θ), (f - e_g) * cos(θ)); atol = 4eps()))
            @test sign(Gθ.foco[1]) == -sign(θ)
            @test Gθ.topologia == G.topologia
        end
        @test_throws ArgumentError geometria_colector(; e_g, n_e = 0)
        @test_throws ArgumentError geometria_colector(; e_g, n_e = 2, topologia = :otra)
        @test_throws ArgumentError geometria_colector(; e_g, n_e = 2, W = -1.0)
        @test_throws ArgumentError geometria_colector(; e_g = NaN, n_e = 2)
    end
end
