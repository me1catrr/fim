# Escritor y lector JSON, metadatos de referencia y comprobación de
# reproducibilidad (ADR-002). Tests de infraestructura, no científicos.

using SHA: sha256

# Funciones del script de la CI (se incluyen aquí, a nivel global, para
# probarlas sobre un repositorio git temporal).
include(joinpath(pkgdir(FIM), "scripts", "comprobar_referencias.jl"))

json_texto(x) = sprint(FIM.escribir_json, x)

@testset "Referencias JSON (ADR-002)" begin

    @testset "Formato exacto y determinista" begin
        x = (a = 1, b = [1.5, -2.0], c = [1.0 2.0; 3.0 4.0], d = "texto",
             e = (f = true, g = nothing), h = Any[(i = 1,), (i = 2,)], vacio = Any[])
        esperado = """
        {
          "a": 1,
          "b": [1.5, -2.0],
          "c": [[1.0, 2.0], [3.0, 4.0]],
          "d": "texto",
          "e": {
            "f": true,
            "g": null
          },
          "h": [
            {
              "i": 1
            },
            {
              "i": 2
            }
          ],
          "vacio": []
        }
        """
        @test json_texto(x) == esperado
        @test json_texto(x) == json_texto(x)
        # Diccionario: claves en orden alfabético, sea cual sea la inserción.
        @test json_texto(Dict("b" => 1, "a" => 2)) == json_texto(Dict("a" => 2, "b" => 1))
        @test json_texto(Dict("b" => 1, "a" => 2)) == "{\n  \"a\": 2,\n  \"b\": 1\n}\n"
        # NamedTuple y vector de pares: se respeta el orden dado.
        @test startswith(json_texto((z = 1, a = 2)), "{\n  \"z\"")
        @test startswith(json_texto(["z" => 1, "a" => 2]), "{\n  \"z\"")
        @test_throws ArgumentError json_texto(["a" => 1, "a" => 2])
        # Ramas restantes: objeto vacío, tupla, matriz de enteros, lista de
        # listas vacías y tipo no admitido.
        @test json_texto((;)) == "{}\n"
        @test json_texto((1, 2.5, "x")) == "[1, 2.5, \"x\"]\n"
        @test json_texto([1 2; 3 4]) == "[[1, 2], [3, 4]]\n"
        @test json_texto(Any[Any[], Any[]]) == "[\n  [],\n  []\n]\n"
        @test_throws ArgumentError json_texto((x = 'c',))
    end

    @testset "Números: ida y vuelta exacta" begin
        valores = [0.1, 1 / 3, π, -2.5e-5, 1e-300, 5e-324, floatmax(Float64),
                   1.0528601558e4, 210e9, 9.2528965559e-4]
        texto = json_texto(valores)
        @test FIM._leer_json(texto) == valores               # igualdad exacta
        @test json_texto([-0.0]) == "[0.0]\n"                # sin «-0.0»
        @test json_texto([3, 4]) == "[3, 4]\n"               # enteros como enteros
        @test FIM._leer_json("[3, 4.0, 1e3]") == Any[3, 4.0, 1000.0]
        @test FIM._leer_json("[3]")[1] isa Int
        @test_throws ArgumentError json_texto([NaN])
        @test_throws ArgumentError json_texto((x = Inf,))
        @test_throws ArgumentError json_texto((x = 1 + 2im,))
        @test json_texto([1//4, Float32(0.5)]) == "[0.25, 0.5]\n"   # otros reales → Float64
    end

    @testset "Cadenas: escape JSON correcto" begin
        s = "comillas \" barra \\ salto\nret\rtab\t control\u01 dólar \$ ñ σ ≤ ·"
        texto = json_texto((s = s,))
        @test occursin("\\u0001", texto)
        @test occursin("\$", texto)                          # `repr` lo escaparía como `\$`
        @test FIM._leer_json(texto)["s"] == s
        @test json_texto((s = :simbolo,)) == "{\n  \"s\": \"simbolo\"\n}\n"
        @test FIM._leer_json("\"a\\u00f1\\/b\\b\\f\"") == "añ/b\b\f"
    end

    @testset "Lector: rechaza JSON no válido" begin
        for malo in ["{", "\"abc", "\"\\q\"", "\"\\u12\"", "\"\\ud800\"", "\"a\nb\"", "+1", "[1.]", "[1, 2", "{\"a\" 1}", "{\"a\": 1,}", "[01]", "nul", "[1] x", "{\"a\": 1, \"a\": 2}"]
            @test_throws ArgumentError FIM._leer_json(malo)
        end
    end

    @testset "escribir_referencia: metadatos y reproducibilidad" begin
        mktempdir() do raiz
            gen = joinpath(raiz, "code", "julia", "referencia", "generar_prueba.jl")
            mkpath(dirname(gen))
            write(gen, "# generador de prueba\n")
            entrada = joinpath(raiz, "code", "julia", "analitica_prueba.jl")
            write(entrada, "# solución analítica de prueba\n")
            destino = joinpath(raiz, "data", "referencia", "prueba.json")
            datos = (caso = "prueba", delta = 9.2528965559e-4, K = [2.0 -1.0; -1.0 2.0])
            kw = (generador = gen, fecha = "2026-11-28", condicion = 2.5,
                  entradas = [entrada], raiz = raiz)

            ruta = escribir_referencia(destino, datos; kw...)
            @test ruta == destino
            primero = read(destino, String)
            doc = leer_referencia(destino)

            @test Set(keys(doc)) == Set(["metadatos", "caso", "delta", "K"])
            @test doc["delta"] == datos.delta
            @test doc["K"] == [[2.0, -1.0], [-1.0, 2.0]]
            @test startswith(primero, "{\n  \"metadatos\": {")   # metadatos primero

            m = doc["metadatos"]
            @test Set(keys(m)) == Set(["esquema", "generador", "fecha", "estado", "fim_jl",
                                       "julia", "condicion", "huellas", "convenciones"])
            @test m["esquema"] == 2
            @test m["generador"] == "code/julia/referencia/generar_prueba.jl"
            @test m["fim_jl"] == string(pkgversion(FIM))
            @test m["julia"] == string(VERSION)
            @test m["fecha"] == "2026-11-28"
            @test m["estado"] == "borrador-ia"
            @test m["condicion"] == 2.5

            # Huellas: generador, entradas, src/*.jl de FIM.jl y Manifest.toml.
            h = m["huellas"]
            @test h["code/julia/referencia/generar_prueba.jl"] == "sha256:" * bytes2hex(sha256(read(gen)))
            @test h["code/julia/analitica_prueba.jl"] == "sha256:" * bytes2hex(sha256(read(entrada)))
            src = sort([f for f in readdir(joinpath(pkgdir(FIM), "src")) if endswith(f, ".jl")])
            @test Set(keys(h)) == Set(vcat("code/julia/referencia/generar_prueba.jl",
                                           "code/julia/analitica_prueba.jl",
                                           ["code/julia/FIM.jl/src/" * f for f in src],
                                           "code/julia/FIM.jl/Manifest.toml"))
            @test h["code/julia/FIM.jl/src/referencia.jl"] ==
                  "sha256:" * bytes2hex(sha256(read(joinpath(pkgdir(FIM), "src", "referencia.jl"))))
            @test h["code/julia/FIM.jl/Manifest.toml"] ==
                  "sha256:" * bytes2hex(sha256(read(joinpath(pkgdir(FIM), "Manifest.toml"))))

            # El bloque de convenios se guarda completo y sin cambios.
            @test m["convenciones"] == FIM._leer_json(json_texto(CONVENCIONES))
            @test Set(keys(m["convenciones"])) == Set(["unidades", "tensiones", "signos", "sistemas"])
            @test m["convenciones"]["unidades"]["angulo"] == "rad (en el texto y en los interactivos, grados)"
            @test m["convenciones"]["tensiones"]["signo"] == "tracción positiva"
            @test occursin("dV/dx̄ = −q_ȳ", m["convenciones"]["signos"]["equilibrio"])
            @test occursin("ADR-012 §4", m["convenciones"]["signos"]["sentido_del_elemento"])
            @test occursin("(0, −g, 0)", m["convenciones"]["sistemas"]["global_fisico"])
            @test occursin("en el plano X₂D–Y₂D", m["convenciones"]["sistemas"]["local_barra"])
            @test occursin("X₂D = −z", m["convenciones"]["sistemas"]["computacional_2d"])
            @test occursin("tracción", primero)                 # UTF-8 sin escapar

            # Ninguna ruta absoluta personal en el fichero.
            @test !occursin(raiz, primero)
            @test !occursin(homedir(), primero)

            # Reproducible: regenerar da los mismos bytes y no deja temporales.
            escribir_referencia(destino, datos; kw...)
            @test read(destino, String) == primero
            @test readdir(dirname(destino)) == ["prueba.json"]

            # Cambiar el generador o una entrada cambia su huella.
            write(gen, "# generador de prueba, versión 2\n")
            write(entrada, "# solución analítica, versión 2\n")
            escribir_referencia(destino, datos; kw...)
            h2 = leer_referencia(destino)["metadatos"]["huellas"]
            @test h2["code/julia/referencia/generar_prueba.jl"] != h["code/julia/referencia/generar_prueba.jl"]
            @test h2["code/julia/analitica_prueba.jl"] != h["code/julia/analitica_prueba.jl"]

            # Dict como datos: claves ordenadas.
            escribir_referencia(destino, Dict("b" => 1, "a" => 2); kw...)
            @test occursin("\"a\": 2,\n  \"b\": 1", read(destino, String))

            # Entradas no válidas.
            @test_throws ArgumentError escribir_referencia(destino, (metadatos = 1,); kw...)
            @test_throws ArgumentError escribir_referencia(destino, [1, 2]; kw...)
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., fecha = "28/11/2026")
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., estado = "aprobado")
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., condicion = 0.5)
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., condicion = Inf)
            @test_throws UndefKeywordError escribir_referencia(destino, datos; generador = gen,
                                                               fecha = "2026-11-28", raiz = raiz)
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., generador = joinpath(raiz, "no-existe.jl"))
            @test_throws ArgumentError escribir_referencia(destino, datos; kw..., entradas = [joinpath(raiz, "no-existe.jl")])
            mktempdir() do fuera
                otro = joinpath(fuera, "generar_fuera.jl")
                write(otro, "#\n")
                @test_throws ArgumentError escribir_referencia(destino, datos; kw..., generador = otro)
            end

            # Si la escritura falla a medias, no queda el temporal y el
            # destino anterior no se toca.
            antes = read(destino, String)
            @test_throws ArgumentError escribir_referencia(destino, (x = NaN,); kw...)
            @test read(destino, String) == antes
            @test readdir(dirname(destino)) == ["prueba.json"]
        end
    end

    @testset "diferencias_referencia (bloques en norma infinito)" begin
        a = FIM._leer_json("""{"x": 1.0, "v": [1.0, 2.0], "s": "a", "b": true, "n": null}""")
        @test isempty(diferencias_referencia(a, deepcopy(a); rtol = 1e-14))
        b = deepcopy(a); b["x"] = 1.0 + 1e-15
        @test isempty(diferencias_referencia(b, a; rtol = 1e-14))   # redondeo
        b["x"] = 1.0 + 1e-6
        @test length(diferencias_referencia(b, a; rtol = 1e-14)) == 1
        b = deepcopy(a); b["v"] = [1.0]
        @test only(diferencias_referencia(b, a; rtol = 1e-14)) == "raiz.v: formas (1,) y (2,)"
        b = deepcopy(a); delete!(b, "s")
        @test only(diferencias_referencia(b, a; rtol = 1e-14)) == "raiz.s: solo en la versionada"
        b = deepcopy(a); b["b"] = 1
        @test length(diferencias_referencia(b, a; rtol = 1e-14)) == 1      # Bool ≠ número
        b = deepcopy(a); b["s"] = "b"
        @test length(diferencias_referencia(b, a; rtol = 1e-14)) == 1
        # Lista: una componente pequeña con ruido relativo grande pero absoluto
        # menor que rtol·‖b‖∞ no es un fallo (cota en norma)…
        ref = Dict("u" => [1.0, 1e-12])
        @test isempty(diferencias_referencia(Dict("u" => [1.0, 1.0001e-12]), ref; rtol = 1e-14))
        # …pero un cambio de signo de una componente significativa sí.
        @test length(diferencias_referencia(Dict("u" => [1.0, -0.5]), Dict("u" => [1.0, 0.5]); rtol = 1e-3)) == 1
        # Matrices: un solo bloque; formas distintas → fallo.
        M = Dict("K" => [[2.0, -1.0], [-1.0, 2.0]])
        @test isempty(diferencias_referencia(Dict("K" => [[2.0, -1.0], [-1.0, 2.0 + 1e-15]]), M; rtol = 1e-14))
        @test length(diferencias_referencia(Dict("K" => [[2.0, -1.0, 0.0], [-1.0, 2.0, 0.0]]), M; rtol = 1e-14)) == 1
        # Un escalar se compara con su propio valor: el ruido cerca de cero no se tolera.
        @test length(diferencias_referencia(Dict("r" => 1e-14), Dict("r" => 0.0); rtol = 1e-10)) == 1
        @test_throws ArgumentError diferencias_referencia(a, a; rtol = -1.0)
        # Escalares que no se comparan en valor (N4, H1; N1 y N3 de la
        # segunda comprobación): solo escalares reales; el resto del objeto se
        # sigue comparando con la misma tolerancia.
        D = Dict("e" => [1e-3, 1e-6], "pendiente" => 2.0, "no_comparar_valor" => ["pendiente"])
        @test isempty(diferencias_referencia(merge(D, Dict("pendiente" => 1.9)), D; rtol = 1e-14))
        @test length(diferencias_referencia(merge(D, Dict("e" => [1e-3, 2e-6])), D; rtol = 1e-6)) == 1
        @test length(diferencias_referencia(merge(D, Dict("pendiente" => "dos")), D; rtol = 1e-14)) == 1   # no escalar
        @test length(diferencias_referencia(merge(D, Dict("pendiente" => true)), D; rtol = 1e-14)) == 1    # Bool
        sin = delete!(deepcopy(D), "pendiente")
        @test !isempty(diferencias_referencia(sin, D; rtol = 1e-14))                                         # ausente
        @test !isempty(diferencias_referencia(merge(D, Dict("no_comparar_valor" => String[])), D; rtol = 1e-14))
        # Un contenedor declarado como exento falla aunque sea igual.
        C = Dict("e" => [1.0, 2.0], "no_comparar_valor" => ["e"])
        @test !isempty(diferencias_referencia(merge(C, Dict("e" => [1.0, 2.5])), C; rtol = 1e-14))
        @test !isempty(diferencias_referencia(C, deepcopy(C); rtol = 1e-14))
        # Claves reservadas: fallo.
        R = Dict("metadatos" => 1.0, "no_comparar_valor" => ["metadatos"])
        @test !isempty(diferencias_referencia(R, deepcopy(R); rtol = 1e-14))
        # Anidado: vale solo en el objeto que lo declara.
        N = Dict("serie" => Dict("p" => 4.0, "no_comparar_valor" => ["p"]), "p" => 1.0)
        @test isempty(diferencias_referencia(Dict("serie" => Dict("p" => 3.9, "no_comparar_valor" => ["p"]), "p" => 1.0), N; rtol = 1e-14))
        @test length(diferencias_referencia(Dict("serie" => Dict("p" => 4.0, "no_comparar_valor" => ["p"]), "p" => 1.1), N; rtol = 1e-14)) == 1
    end

    @testset "Comprobación de reproducibilidad (script de la CI)" begin
        proyecto = pkgdir(FIM)
        Sys.which("git") === nothing ? (@test_skip "git no disponible") : mktempdir() do raiz
            git(args...) = run(pipeline(`git -C $raiz $args`; stdout = devnull, stderr = devnull))
            git("init", "-q")
            git("config", "user.email", "ci@example.invalid")
            git("config", "user.name", "CI")
            git("config", "commit.gpgsign", "false")

            ok, inf = comprobar_referencias(raiz; proyecto)
            @test ok
            @test any(contains("nada que comprobar"), inf)

            gen = joinpath(raiz, "code", "julia", "referencia", "generar_bprueba.jl")
            mkpath(dirname(gen))
            escribir_generador(valor) = write(gen, """
                using FIM
                raiz = normpath(joinpath(@__DIR__, "..", "..", ".."))
                escribir_referencia(joinpath(raiz, "data", "referencia", "bprueba.json"),
                                    (valor = $valor,); generador = @__FILE__,
                                    fecha = "2026-11-28", condicion = 1, raiz = raiz)
                """)
            escribir_generador(1.25)

            # Generado pero sin versionar → fallo.
            ok, inf = comprobar_referencias(raiz; proyecto)
            @test !ok
            @test any(contains("no está versionado"), inf)

            git("add", "-A"); git("commit", "-q", "-m", "referencia")
            ok, inf = comprobar_referencias(raiz; proyecto)
            @test ok
            @test any(contains("idéntico: data/referencia/bprueba.json"), inf)

            # Diferencia de redondeo en el versionado (otra plataforma) → equivalente.
            json = joinpath(raiz, "data", "referencia", "bprueba.json")
            write(json, replace(read(json, String), "\"valor\": 1.25" => "\"valor\": 1.2500000000000002"))
            git("commit", "-q", "-am", "otra plataforma")
            ok, inf = comprobar_referencias(raiz; proyecto)
            @test ok
            @test any(contains("equivalente"), inf)
            git("checkout", "-q", "--", ".")

            # Cambio real de datos sin regenerar el JSON versionado → fallo.
            escribir_generador(1.5)
            ok, inf = comprobar_referencias(raiz; proyecto)
            @test !ok
            @test any(contains("raiz.valor"), inf)
            git("checkout", "-q", "--", ".")

            # JSON sin metadatos → fallo.
            write(joinpath(raiz, "data", "referencia", "manual.json"), "{\"x\": 1}\n")
            ok, inf = comprobar_referencias(raiz; proyecto, ejecutar = false)
            @test !ok
            @test any(contains("sin bloque «metadatos»"), inf)
            rm(joinpath(raiz, "data", "referencia", "manual.json"))

            # JSON con metadatos pero sin κ → fallo.
            write(joinpath(raiz, "data", "referencia", "sinkappa.json"),
                  "{\"metadatos\": {\"generador\": \"code/julia/referencia/generar_bprueba.jl\"}}\n")
            ok, inf = comprobar_referencias(raiz; proyecto, ejecutar = false)
            @test !ok
            @test any(contains("falta metadatos.condicion"), inf)
            rm(joinpath(raiz, "data", "referencia", "sinkappa.json"))

            # Un generador que no escribe ningún JSON → aviso (no fallo).
            write(joinpath(raiz, "code", "julia", "referencia", "generar_bvacio.jl"), "# no escribe nada\n")
            ok, inf = comprobar_referencias(raiz; proyecto)
            @test ok
            @test any(contains("AVISO code/julia/referencia/generar_bvacio.jl"), inf)
        end
    end
end
