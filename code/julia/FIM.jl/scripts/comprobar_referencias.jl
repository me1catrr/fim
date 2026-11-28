# Comprueba que regenerar `data/referencia/*.json` no produce diferencias
# (ADR-002). Lo ejecuta la CI en el trabajo Julia.
#
#   julia --project=code/julia/FIM.jl code/julia/FIM.jl/scripts/comprobar_referencias.jl
#
# Pasos:
#   1. ejecuta cada `code/julia/referencia/generar_*.jl` en un proceso nuevo
#      (con el entorno de FIM.jl), que reescribe su JSON en el sitio;
#   2. compara cada `data/referencia/*.json` con su versión en HEAD:
#      - bytes idénticos → «idéntico»;
#      - si no, estructura y cadenas idénticas y números equivalentes por
#        bloques (`diferencias_referencia`: ‖a − b‖∞ ≤ rtol·‖b‖∞ en cada
#        lista numérica o número suelto) → «equivalente»;
#      - en otro caso → fallo, con la lista de diferencias;
#   3. falla también si un JSON no está versionado, no tiene `metadatos` o
#      `metadatos.condicion`, su generador no se ha ejecutado o un JSON
#      versionado ha desaparecido; avisa si un generador no escribe ningún
#      JSON.
#
# Modifica el árbol de trabajo (regenera los JSON). Si todo es idéntico, no
# queda ningún cambio; si falla, `git diff data/referencia` muestra qué ha
# cambiado.
#
# Tolerancia: rtol = C_REPRO·κ·eps, con κ = `metadatos.condicion` (el mayor
# entre la versión regenerada y la versionada) y C_REPRO = 100.
# - En la misma plataforma (sistema operativo, arquitectura, versión de
#   Julia y sus bibliotecas numéricas) la salida es idéntica byte a byte.
# - Entre plataformas (macOS arm64 frente a Linux x86_64) cambian los núcleos
#   de BLAS/LAPACK y el uso de FMA. Un algoritmo estable hacia atrás da una
#   solución con ‖x̂ − x‖ ≤ c·κ·eps·‖x‖ (en norma y en variables escaladas),
#   con c del orden de n; dos plataformas difieren a lo sumo en 2c·κ·eps.
#   Las magnitudes derivadas con unas pocas operaciones bien condicionadas
#   añaden unas decenas de eps. C_REPRO = 100 cubre 2c ≤ 50, es decir,
#   modelos de hasta ≈ 25 gdl (el mayor actual, B-08 con 4 elementos, tiene
#   15 gdl, 12 libres); para modelos mayores, el generador debe declarar un
#   κ multiplicado por n/25.
# - La cota es en norma, por eso la comparación es por bloques en norma
#   infinito; una magnitud que se obtenga por cancelación (M y V de Hermite,
#   F = P − X sen α…) exige declarar κ multiplicado por su factor de
#   amplificación (lo indica `escribir_referencia`).
# - Un cambio real de modelo o de datos produce diferencias de muchos
#   órdenes de magnitud mayores, y cambia además las huellas de los
#   metadatos, que se comparan exactamente.

using FIM

const C_REPRO = 100

relativa(ruta, raiz) = join(splitpath(relpath(ruta, raiz)), "/")

function generadores(raiz)
    dir = joinpath(raiz, "code", "julia", "referencia")
    isdir(dir) || return String[]
    return sort!([joinpath(dir, f) for f in readdir(dir)
                  if startswith(f, "generar_") && endswith(f, ".jl")])
end

function ejecutar_generador(generador, proyecto)
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$proyecto $generador`
    run(cmd)
    return nothing
end

function json_versionado(raiz, rel)
    io = IOBuffer()
    ok = success(pipeline(`git -C $raiz show HEAD:$rel`; stdout = io, stderr = devnull))
    return ok ? String(take!(io)) : nothing
end

function jsons_versionados(raiz)
    salida = read(`git -C $raiz ls-files -- data/referencia`, String)
    return [l for l in split(salida, '\n') if endswith(l, ".json")]
end

"""
    comprobar_referencias(raiz; proyecto, ejecutar = true) -> (ok, informe)

Regenera las referencias (si `ejecutar`) y las compara con HEAD. Devuelve
`ok::Bool` y las líneas del informe.
"""
function comprobar_referencias(raiz; proyecto, ejecutar::Bool = true)
    informe = String[]
    ok = true
    gens = generadores(raiz)
    rel_gens = Set(relativa(g, raiz) for g in gens)
    if ejecutar
        for g in gens
            push!(informe, "generado: $(relativa(g, raiz))")
            ejecutar_generador(g, proyecto)
        end
    end

    dir = joinpath(raiz, "data", "referencia")
    actuales = isdir(dir) ? sort!([joinpath(dir, f) for f in readdir(dir) if endswith(f, ".json")]) : String[]
    rel_actuales = Set(relativa(j, raiz) for j in actuales)
    for rel in jsons_versionados(raiz)
        if !(rel in rel_actuales)
            push!(informe, "FALLO $rel: está versionado pero ha desaparecido al regenerar")
            ok = false
        end
    end
    isempty(gens) && isempty(actuales) &&
        push!(informe, "sin generadores ni JSON de referencia: nada que comprobar")

    for j in actuales
        rel = relativa(j, raiz)
        doc = try
            leer_referencia(j)
        catch e
            push!(informe, "FALLO $rel: no es JSON válido ($(sprint(showerror, e)))")
            ok = false
            continue
        end
        meta = doc isa AbstractDict ? get(doc, "metadatos", nothing) : nothing
        if !(meta isa AbstractDict) || !haskey(meta, "generador")
            push!(informe, "FALLO $rel: sin bloque «metadatos» (escríbase con escribir_referencia; ADR-002)")
            ok = false
            continue
        end
        if !(meta["generador"] in rel_gens)
            push!(informe, "FALLO $rel: su generador $(meta["generador"]) no existe o no se ha ejecutado")
            ok = false
            continue
        end
        κ = get(meta, "condicion", nothing)
        if !(κ isa Real && !(κ isa Bool) && isfinite(κ) && κ >= 1)
            push!(informe, "FALLO $rel: falta metadatos.condicion (κ ≥ 1): sin κ no hay tolerancia de reproducibilidad justificada")
            ok = false
            continue
        end
        versionado = json_versionado(raiz, rel)
        if versionado === nothing
            push!(informe, "FALLO $rel: no está versionado en HEAD")
            ok = false
        elseif versionado == read(j, String)
            push!(informe, "idéntico: $rel")
        else
            ref = FIM._leer_json(versionado)
            κs = [get(meta, "condicion", nothing),
                  ref isa AbstractDict && get(ref, "metadatos", nothing) isa AbstractDict ?
                      get(ref["metadatos"], "condicion", nothing) : nothing]
            if !all(κ -> κ isa Real && !(κ isa Bool) && isfinite(κ) && κ >= 1, κs)
                push!(informe, "FALLO $rel: falta metadatos.condicion (κ ≥ 1) en la versión regenerada o en la versionada; sin κ no hay tolerancia justificada")
                ok = false
                continue
            end
            rtol = C_REPRO * maximum(κs) * eps(Float64)
            difs = diferencias_referencia(doc, ref; rtol = rtol)
            if isempty(difs)
                push!(informe, "equivalente (solo redondeo, rtol = $C_REPRO·κ·eps = $rtol): $rel")
            else
                push!(informe, "FALLO $rel: $(length(difs)) diferencia(s) con HEAD (rtol = $rtol)")
                append!(informe, "    " .* first(difs, 20))
                ok = false
            end
        end
    end
    escritos = Set(String[])
    for j in actuales
        d = try leer_referencia(j) catch; nothing end
        d isa AbstractDict && get(d, "metadatos", nothing) isa AbstractDict &&
            push!(escritos, string(get(d["metadatos"], "generador", "")))
    end
    for g in sort!(collect(rel_gens))
        g in escritos || push!(informe, "AVISO $g: no ha escrito ningún JSON en data/referencia")
    end
    return ok, informe
end

if abspath(PROGRAM_FILE) == @__FILE__
    raiz = normpath(joinpath(@__DIR__, "..", "..", "..", ".."))
    ok, informe = comprobar_referencias(raiz; proyecto = normpath(joinpath(@__DIR__, "..")))
    foreach(println, informe)
    println(ok ? "Referencias reproducibles." : "Las referencias NO son reproducibles.")
    exit(ok ? 0 : 1)
end
