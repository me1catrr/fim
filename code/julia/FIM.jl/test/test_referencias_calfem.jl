# N2d: B-07 (exs_bar2 y exs_beam2) y B-24 (brazo de ADR-012 §4, directo e
# invertido) frente a una implementación EXTERNA: las salidas de
# calfem-python v3.6.16 guardadas en data/externos/calfem/*.json (PR #26).
# Criterios de tolerancia y clasificación, y lo que no se contrasta (edi,
# eci): ejemplos/referencias_calfem.jl.
# Requiere test_benchmarks_basicos.jl, test_benchmarks_distribuidas.jl y
# test_benchmarks_porticos.jl.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "ejemplos", "referencias_calfem.jl"))

const DIR_CALFEM = joinpath(FIM.raiz_repositorio(), "data", "externos", "calfem")

# Solución de resolver_b22 (B-22, construida desde coordenadas físicas) con
# la forma de resolver_caso_calfem, para pasarla por el mismo contraste.
function adaptar_b22(s, caso; A, I)
    props = [(g = gdl_elemento(s.gdl, el), ex = coordenadas_elemento(s.coord, el)[1],
              ey = coordenadas_elemento(s.coord, el)[2], E = s.Es[e], A = A, I = I, qx = 0.0, qy = 0.0)
             for (e, el) in enumerate(s.elementos)]
    sol = (; K = s.K, f = s.f, u = s.u, r = s.r, props, prescritos = s.prescritos, gpn = 3,
           diagnostico = s.diagnostico)
    npts = [length(e["x"]) for e in caso["resultados"]["esfuerzos"]]
    return merge(sol, (esf = esfuerzos_calfem(sol, npts),))
end

@testset "Referencias externas de CALFEM (N2d)" begin
    # Si faltan las referencias, el test FALLA (no se omite): son datos
    # versionados del repositorio.
    @test isfile(joinpath(DIR_CALFEM, "b07.json"))
    @test isfile(joinpath(DIR_CALFEM, "b24.json"))
    b07 = leer_referencia(joinpath(DIR_CALFEM, "b07.json"))
    b24 = leer_referencia(joinpath(DIR_CALFEM, "b24.json"))
    casos = (("B-07 · exs_bar2", b07["casos"]["exs_bar2"], true),
             ("B-07 · exs_beam2", b07["casos"]["exs_beam2"], true),
             ("B-24 · brazo de B-22", b24["casos"]["brazo_b22"], false),
             ("B-24 · brazo de B-22 invertido", b24["casos"]["brazo_b22_invertido"], false))

    @testset "Procedencia de las referencias" begin
        for d in (b07, b24)
            ext = d["metadatos"]["implementacion_externa"]
            @test ext["paquete"] == "calfem-python" && ext["version"] == "3.6.16"
            @test ext["commit"] == "dc7d250bb7502a45f1b407b9cbc9c7bcc1a00b90"
            @test ext["licencia"] == "MIT"
            @test all(c["superada"] for c in d["metadatos"]["comprobacion_convenios"])
        end
        # Los dos pilares de exs_beam2 van de la cabeza a la base (ex/ey del JSON).
        els = b07["casos"]["exs_beam2"]["modelo"]["elementos"]
        @test els[1]["ex"] == [0.0, 0.0] && els[1]["ey"] == [4.0, 0.0]
        @test els[2]["ex"] == [6.0, 6.0] && els[2]["ey"] == [4.0, 0.0]
    end

    @testset "Topología de FIM frente al edof y los ex/ey del JSON" begin
        for (nombre, caso, _) in casos
            m = caso["modelo"]
            gpn = m["gdl_por_nudo"]
            nudos = haskey(m, "nudos") ? m["nudos"] : m["nudos_2d"]
            coord = reduce(vcat, [Float64.(p)' for p in nudos])
            gdl = numerar_gdl(length(nudos), gpn)
            for el in m["elementos"]
                par = _nudos_elemento(el, gpn)
                @test gdl_elemento(gdl, par) == Int.(el["edof"])
                @test coordenadas_elemento(coord, par) == (Float64.(el["ex"]), Float64.(el["ey"]))
            end
        end
    end

    @testset "Contraste con CALFEM: $nombre" for (nombre, caso, hiper) in casos
        s = resolver_caso_calfem(caso)
        c, info = comparar_calfem(s, caso; hiperestatica = hiper)
        @test sin_fallos(c) == String[]
        vi = nombres(c, VE)
        @test any(contains("desplazamientos"), vi)
        # Hiperestáticos: reacciones y esfuerzos también son verificación
        # externa; en el brazo isostático salen de la estática.
        @test any(contains("reacciones en los gdl prescritos"), vi) == hiper
        @test any(contains("N en los puntos"), vi) == hiper
        # Los residuos se comparan solo con cota absoluta.
        @test any(x -> x.categoria == RESIDUO && contains(x.nombre, "gdl libres"), c)
        # Tope de la tolerancia (H-11, N-3): rtol < 10⁻⁹. κ̃, κ₂, rtol y el
        # margen de cada caso se registran en la salida del test y en el README.
        @test info.rtol < 1e-9
        @test info.margen <= 1
        @info "CALFEM · $nombre" kappa_escalado = info.kappa_escalado kappa2 = info.kappa2 rtol = info.rtol margen = info.margen
    end

    @testset "Cargas con las nodales equivalentes frente a CALFEM (exs_beam2)" begin
        caso = b07["casos"]["exs_beam2"]
        fref = Float64.(caso["modelo"]["cargas_nodales_con_equivalentes"])
        tol = 10eps() * maximum(abs, fref)
        @test contraste_componentes("f con equivalentes", VE, resolver_caso_calfem(caso).f, fref; atol = tol).cumple
        @test !contraste_componentes("f con equivalentes", VE,
                                     resolver_caso_calfem(caso; mutacion = :fe_momentos_signo).f, fref; atol = tol).cumple
    end

    @testset "Metatests (solo en el motor de FIM)" begin
        for (nombre, caso, hiper) in casos
            # E del primer elemento × 2: fallan todas las comprobaciones de
            # verificación externa y ninguna otra.
            c, _ = comparar_calfem(resolver_caso_calfem(caso; fE1 = 2.0), caso; hiperestatica = hiper)
            for x in c
                @test x.cumple == (x.categoria != VE)
            end
            # Sentido i→j de la recuperación de esfuerzos (H-6): con cada
            # elemento recorrido de j a i, u y r no cambian, pero M sí (cambia
            # de signo y de orden); falla M y nada de u ni r.
            if caso["modelo"]["gdl_por_nudo"] == 3
                c, _ = comparar_calfem(resolver_caso_calfem(caso; mutacion = :sentido_esfuerzos), caso; hiperestatica = hiper)
                falla(t) = any(!x.cumple for x in c if contains(x.nombre, t))
                @test falla("M en los puntos")
                @test !falla("N en los puntos")
                @test !falla("desplazamientos") && !falla("giros") && !falla("reacciones") && !falla("residuo")
                # ȳ girado −90° en la recuperación (N-4): fallan V y M, no N.
                c, _ = comparar_calfem(resolver_caso_calfem(caso; mutacion = :ybar_menos90), caso; hiperestatica = hiper)
                @test falla("V en los puntos") && falla("M en los puntos") && !falla("N en los puntos")
                @test !falla("desplazamientos") && !falla("reacciones")
                # V con el signo cambiado solo en la recuperación: falla V y nada más.
                c, _ = comparar_calfem(resolver_caso_calfem(caso; mutacion = :signo_V), caso; hiperestatica = hiper)
                @test [x.nombre for x in c if !x.cumple] == ["V en los puntos de cálculo frente a CALFEM"]
            end
        end
        # exs_beam2 (carga repartida en el dintel): momentos de las cargas
        # nodales equivalentes con el signo cambiado → fallan los
        # desplazamientos y los giros.
        caso = b07["casos"]["exs_beam2"]
        c, _ = comparar_calfem(resolver_caso_calfem(caso; mutacion = :fe_momentos_signo), caso; hiperestatica = true)
        @test !any(x.cumple for x in c if contains(x.nombre, "desplazamientos") || contains(x.nombre, "giros"))
        @test_throws ArgumentError resolver_caso_calfem(caso; mutacion = :otra)
    end

    @testset "B-24 · el modelo propio de B-22 (resolver_b22) frente a CALFEM" begin
        # resolver_b22 construye la geometría desde coordenadas físicas (B-21)
        # y no lee el JSON: contrasta además el planteamiento de B-22. Pasa por
        # el mismo contraste que resolver_caso_calfem (H-4: cada esfuerzo con
        # su propia cota de recuperación).
        for (inv, clave) in ((false, "brazo_b22"), (true, "brazo_b22_invertido"))
            caso = b24["casos"][clave]
            s = resolver_b22(; DATOS_B22..., invertir = inv)
            sa = adaptar_b22(s, caso; A = DATOS_B22.A, I = DATOS_B22.I)
            c, info = comparar_calfem(sa, caso; hiperestatica = false)
            @test sin_fallos(c) == String[]
            # Valores físicos (u_y, u_z, θ_x): la referencia es la conversión
            # que hizo el script de la coordinadora a partir de u de CALFEM
            # (derivados_adr012), no una salida de CALFEM. Se contrastan como
            # verificación redundante de la vuelta a físicos (B-21).
            U = escala_error_externa(sa)
            fis = caso["derivados_adr012"]["desplazamientos_fisicos"]
            g = s.gdl
            @test contraste_componentes("u_y", VR, [f_[1] for f_ in s.fis], [Float64(d["u_y"]) for d in fis];
                                        atol = info.rtol .* U[g[:, 2]]).cumple
            @test contraste_componentes("u_z", VR, [f_[2] for f_ in s.fis], [Float64(d["u_z"]) for d in fis];
                                        atol = info.rtol .* U[g[:, 1]]).cumple
            @test contraste_componentes("θ_x", VR, [f_[3] for f_ in s.fis], [Float64(d["theta_x"]) for d in fis];
                                        atol = info.rtol .* U[g[:, 3]]).cumple
        end
    end
end
