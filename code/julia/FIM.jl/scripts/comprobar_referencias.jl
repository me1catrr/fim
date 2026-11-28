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
#      - si no, números con |a − b| ≤ RTOL_REPRO·max(|a|, |b|) e igualdad
#        exacta en el resto → «equivalente»;
#      - en otro caso → fallo, con la lista de diferencias;
#   3. falla también si un JSON no está versionado, no tiene `metadatos`,
#      su generador no se ha ejecutado o un JSON versionado ha desaparecido.
#
# Modifica el árbol de trabajo (regenera los JSON). Si todo es idéntico, no
# queda ningún cambio; si falla, `git diff data/referencia` muestra qué ha
# cambiado.
#
# RTOL_REPRO = 1e-10. En la misma plataforma la salida es idéntica byte a
# byte. Entre plataformas (macOS arm64 frente a Linux x86_64) cambian los
# núcleos de BLAS/LAPACK y el uso de FMA, y los resultados pueden diferir en
# los últimos bits. Para un sistema resuelto con un algoritmo estable hacia
# atrás, cada resultado tiene un error relativo ≲ κ·eps respecto del exacto,
# así que dos plataformas difieren a lo sumo ≈ 2κ·eps; con κ ≤ 4·10⁵ (orden
# del número de condición escalado de los modelos del núcleo, que cada
# generador registra) eso da ≤ 1,8·10⁻¹⁰. Un cambio real de modelo o de
# datos produce diferencias de muchos órdenes de magnitud mayores. No hay
# tolerancia absoluta: los JSON no deben guardar ruido de redondeo.

using FIM

const RTOL_REPRO = 1e-10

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
        versionado = json_versionado(raiz, rel)
        if versionado === nothing
            push!(informe, "FALLO $rel: no está versionado en HEAD")
            ok = false
        elseif versionado == read(j, String)
            push!(informe, "idéntico: $rel")
        else
            difs = diferencias_referencia(FIM._leer_json(versionado), doc; rtol = RTOL_REPRO)
            if isempty(difs)
                push!(informe, "equivalente (solo redondeo, rtol = $RTOL_REPRO): $rel")
            else
                push!(informe, "FALLO $rel: $(length(difs)) diferencia(s) con HEAD")
                append!(informe, "    " .* first(difs, 20))
                ok = false
            end
        end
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
