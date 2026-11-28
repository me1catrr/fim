# N2d: B-07 (exs_bar2 y exs_beam2) y B-24 (brazo de ADR-012 §4, directo e
# invertido) frente a una implementación EXTERNA: las salidas de
# calfem-python v3.6.16 guardadas en data/externos/calfem/*.json (PR #26).
# Criterios de tolerancia y clasificación: ejemplos/referencias_calfem.jl.
# Requiere test_benchmarks_basicos.jl, test_benchmarks_distribuidas.jl y
# test_benchmarks_porticos.jl.

using LinearAlgebra

include(joinpath(pkgdir(FIM), "ejemplos", "referencias_calfem.jl"))

const DIR_CALFEM = joinpath(FIM.raiz_repositorio(), "data", "externos", "calfem")

@testset "Referencias externas de CALFEM (N2d)" begin
    if !isfile(joinpath(DIR_CALFEM, "b07.json")) || !isfile(joinpath(DIR_CALFEM, "b24.json"))
        @test_skip "faltan data/externos/calfem/b07.json o b24.json"
    else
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
            # Los pilares de exs_beam2 van de la cabeza a la base (ex/ey del JSON).
            el1 = b07["casos"]["exs_beam2"]["modelo"]["elementos"][1]
            @test el1["ey"] == [4.0, 0.0]
        end

        @testset "Contraste con CALFEM: $nombre" for (nombre, caso, hiper) in casos
            s = resolver_caso_calfem(caso)
            c, κ = comparar_calfem(s, caso; hiperestatica = hiper)
            @test sin_fallos(c) == String[]
            vi = nombres(c, VE)
            @test any(contains("desplazamientos"), vi)
            # Hiperestáticos: reacciones y esfuerzos también son verificación
            # independiente; en el brazo isostático salen de la estática.
            @test any(contains("reacciones en los gdl prescritos"), vi) == hiper
            @test any(contains("N en los puntos"), vi) == hiper
            # Los residuos se comparan solo con cota absoluta.
            @test any(x -> x.categoria == RESIDUO && contains(x.nombre, "gdl libres"), c)
        end

        @testset "Metatests (solo en el motor de FIM)" begin
            for (nombre, caso, hiper) in casos
                # E del primer elemento × 2: fallan todas las comprobaciones de
                # verificación independiente y ninguna otra.
                c, _ = comparar_calfem(resolver_caso_calfem(caso; fE1 = 2.0), caso; hiperestatica = hiper)
                for x in c
                    if x.categoria == VE
                        @test !x.cumple
                    else
                        @test x.cumple
                    end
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
            # resolver_b22 construye la geometría desde coordenadas físicas
            # (B-21) y no lee el JSON: contrasta además el planteamiento de B-22.
            for (inv, clave) in ((false, "brazo_b22"), (true, "brazo_b22_invertido"))
                caso = b24["casos"][clave]
                s = resolver_b22(; DATOS_B22..., invertir = inv)
                rtol, _ = rtol_externo(s)
                res = caso["resultados"]
                @test contraste_bloque("u", VE, s.u, Float64.(res["desplazamientos"]); rtol).cumple
                fis = caso["derivados_adr012"]["desplazamientos_fisicos"]
                @test contraste_bloque("u_y", VE, [f_[1] for f_ in s.fis], [Float64(d["u_y"]) for d in fis]; rtol).cumple
                @test contraste_bloque("u_z", VE, [f_[2] for f_ in s.fis], [Float64(d["u_z"]) for d in fis]; rtol).cumple
                @test contraste_bloque("θ_x", VE, [f_[3] for f_ in s.fis], [Float64(d["theta_x"]) for d in fis]; rtol).cumple
                # Esfuerzos en los extremos de cada elemento (estática; con la
                # amplificación por bloques de su recuperación).
                am = amplificacion_bloque_momentos(s, s.Es, e -> DATOS_B22.I)
                for comp in ("N", "V", "M")
                    fim = reduce(vcat, [getfield(e, Symbol(comp)) for e in s.esf])
                    ref = reduce(vcat, [Float64.(e[comp]) for e in res["esfuerzos"]])
                    @test contraste_bloque(comp, CI, fim, ref; rtol, amplificacion = am).cumple
                end
            end
        end
    end
end
